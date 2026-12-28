import type { Database } from '../../db';
import type { matchStatus } from '../../db/schemas';
import type { SeatColor } from '../../engine/board';
import type { Player } from '../players/player';

import { and, eq } from 'drizzle-orm';

import { savedRecord } from '../../db/saved-record';
import { matches, matchPlayers } from '../../db/schemas';
import { seatColors } from '../../engine/board';
import { AppError } from '../../lib/errors';
import { requireNoOpenMatch } from './open-match';

export interface Person {
  color: SeatColor | null;
  name: string;
  playerId: string;
}

export interface LiveState {
  // Null once the match started.
  code: string | null;
  hostId: string;
  // In the order they joined.
  people: readonly Person[];
  removedIds: readonly string[];
  status: (typeof matchStatus.enumValues)[number];
  version: number;
}

// The same answer for a code that is unknown and one of a started match.
export const codeNotFound = () =>
  new AppError('CODE_NOT_FOUND', 'No game has this code', 404);

// Colors in turn order, then those with none yet.
const turnOf = ({ color }: Person) =>
  color === null ? seatColors.length : seatColors.indexOf(color);

function personAfter(people: readonly Person[], playerId: string): string {
  const order = people.toSorted(
    (first, second) => turnOf(first) - turnOf(second),
  );
  const index = order.findIndex((person) => person.playerId === playerId);
  return order[(index + 1) % order.length]?.playerId ?? playerId;
}

// One match in memory. Its actions run one at a time, and each change is saved before anyone hears of it.
export class LiveMatch {
  readonly id: string;
  readonly #database: Database;
  readonly #onDeleted: () => void;
  readonly #listeners = new Set<(state: LiveState) => void>();
  #queue: Promise<unknown> = Promise.resolve();
  #state: LiveState;

  constructor(
    id: string,
    state: LiveState,
    database: Database,
    onDeleted: () => void,
  ) {
    this.id = id;
    this.#state = state;
    this.#database = database;
    this.#onDeleted = onDeleted;
  }

  get state(): LiveState {
    return this.#state;
  }

  // Gives the function that stops listening.
  onChange(listener: (state: LiveState) => void): () => void {
    this.#listeners.add(listener);
    return () => {
      this.#listeners.delete(listener);
    };
  }

  async join(
    { id: playerId, name }: Pick<Player, 'id' | 'name'>,
    code: string,
  ): Promise<void> {
    return this.#inTurn(async () => {
      const { people, removedIds } = this.#state;
      if (this.#state.code !== code) {
        throw codeNotFound();
      }
      if (removedIds.includes(playerId)) {
        throw new AppError(
          'REMOVED',
          'The host removed you from this game',
          403,
        );
      }
      // A join sent again, as when its answer was lost.
      if (this.#personOf(playerId)) {
        return;
      }
      if (people.length >= seatColors.length) {
        throw new AppError('MATCH_FULL', 'This game is full', 409);
      }
      await this.#save(
        { people: [...people, { color: null, name, playerId }] },
        async (transaction) => {
          await requireNoOpenMatch(transaction, playerId);
          await transaction
            .insert(matchPlayers)
            .values({ matchId: this.id, playerId });
        },
      );
    });
  }

  async pickColor(playerId: string, color: SeatColor): Promise<void> {
    return this.#inTurn(async () => {
      const { people, status } = this.#state;
      const person = this.#personOf(playerId);
      const isTaken = people.some((other) => other.color === color);
      if (status !== 'lobby' || !person || isTaken) {
        return;
      }
      await this.#save(
        {
          people: people.map((other) =>
            other === person ? { ...other, color } : other,
          ),
        },
        async (transaction) => {
          await transaction
            .update(matchPlayers)
            .set({ color })
            .where(this.#recordOf(playerId));
        },
      );
    });
  }

  async removePlayer(hostId: string, playerId: string): Promise<void> {
    return this.#inTurn(async () => {
      const { people, removedIds, status } = this.#state;
      const isAllowed =
        status === 'lobby' &&
        hostId === this.#state.hostId &&
        hostId !== playerId;
      if (!isAllowed || !this.#personOf(playerId)) {
        return;
      }
      await this.#save(
        {
          people: people.filter((person) => person.playerId !== playerId),
          removedIds: [...removedIds, playerId],
        },
        async (transaction) => {
          await transaction
            .update(matchPlayers)
            .set({ removedAt: new Date() })
            .where(this.#recordOf(playerId));
        },
      );
    });
  }

  // For good. The last person to go takes the match with them.
  async leave(playerId: string): Promise<void> {
    return this.#inTurn(async () => {
      const { hostId, people } = this.#state;
      if (!this.#personOf(playerId)) {
        return;
      }
      const staying = people.filter((person) => person.playerId !== playerId);
      if (staying.length === 0) {
        await this.#database.delete(matches).where(eq(matches.id, this.id));
        this.#state = { ...this.#state, code: null, people: staying };
        this.#onDeleted();
        return;
      }
      await this.#save(
        {
          hostId: hostId === playerId ? personAfter(people, playerId) : hostId,
          people: staying,
        },
        async (transaction) => {
          await transaction
            .delete(matchPlayers)
            .where(this.#recordOf(playerId));
        },
      );
    });
  }

  // The new name is already saved with the profile.
  async rename(playerId: string, name: string): Promise<void> {
    return this.#inTurn(() => {
      this.#tell({
        ...this.#state,
        people: this.#state.people.map((person) =>
          person.playerId === playerId ? { ...person, name } : person,
        ),
      });
    });
  }

  async #inTurn<Done>(action: () => Done | Promise<Done>): Promise<Done> {
    const done = this.#queue.then(action);
    // A failed action does not stop the ones behind it.
    this.#queue = done.catch(() => undefined);
    return done;
  }

  #personOf(playerId: string): Person | undefined {
    return this.#state.people.find((person) => person.playerId === playerId);
  }

  #recordOf(playerId: string) {
    return and(
      eq(matchPlayers.matchId, this.id),
      eq(matchPlayers.playerId, playerId),
    );
  }

  // Saves [change] together with what [write] does. A failed save changes nothing and tells nobody.
  async #save(
    change: Partial<LiveState>,
    write: (transaction: Database) => Promise<void>,
  ): Promise<void> {
    const { version } = this.#state;
    const next = { ...this.#state, ...change, version: version + 1 };
    await this.#database.transaction(async (transaction) => {
      await write(transaction);
      savedRecord(
        await transaction
          .update(matches)
          .set({
            hostId: next.hostId,
            lastActiveAt: new Date(),
            version: next.version,
          })
          .where(and(eq(matches.id, this.id), eq(matches.version, version)))
          .returning({ id: matches.id }),
      );
    });
    this.#tell(next);
  }

  #tell(state: LiveState): void {
    this.#state = state;
    for (const listener of this.#listeners) {
      listener(state);
    }
  }
}
