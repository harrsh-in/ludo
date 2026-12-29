import type { Database } from '../../db';
import type { matchStatus } from '../../db/schemas';
import type { SeatColor } from '../../engine/board';
import type { Turn, TurnPhase } from '../../engine/turn';
import type { Player } from '../players/player';
import type { Link } from './connections';
import type { ServerMessage } from './match-messages';
import type { FastifyBaseLogger } from 'fastify';

import { and, eq, inArray, lt } from 'drizzle-orm';

import { savedRecord } from '../../db/saved-record';
import { matches, matchPlayers } from '../../db/schemas';
import { seatColors } from '../../engine/board';
import { freeBotName } from '../../engine/bot-names';
import { activeSeat, legalMoves, startMatch } from '../../engine/ludo-match';
import {
  giveTurnSeatToBot,
  nextTurn,
  resumeTurn,
  startMove,
  startRoll,
} from '../../engine/turn';
import { AppError } from '../../lib/errors';
import { Connections } from './connections';
import { Countdown } from './countdown';
import { freeCode } from './match-code';
import { closeCodes } from './match-messages';
import { inAMatch, lockedBusyPlayers, requireNoOpenMatch } from './open-match';
import { personAfter, seatsFor } from './seating';

// How long a person has for each tap, then a bot plays that turn.
const tapTimeMs = 20_000;
// How long a host may be away before another one online is host.
const hostGraceMs = 60_000;
const retryMs = 1000;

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
  // Null in the lobby.
  turn: Turn | null;
  version: number;
}

export interface LiveMatchContext {
  database: Database;
  logger: FastifyBaseLogger;
  onDeleted: () => void;
}

// The same answer for a code that is unknown and one of a started match.
export const codeNotFound = () =>
  new AppError('CODE_NOT_FOUND', 'No game has this code', 404);

// One match in memory. Its actions run one at a time, and each change is saved before anyone hears of it. Time passes only while a person is online.
export class LiveMatch {
  readonly id: string;
  readonly #context: LiveMatchContext;
  readonly #connections = new Connections();
  readonly #turnCountdown = new Countdown();
  readonly #hostCountdown = new Countdown();
  #queue: Promise<unknown> = Promise.resolve();
  #state: LiveState;

  constructor(id: string, state: LiveState, context: LiveMatchContext) {
    this.id = id;
    this.#state = state;
    this.#context = context;
  }

  get state(): LiveState {
    return this.#state;
  }

  has(playerId: string): boolean {
    return this.#personOf(playerId) !== undefined;
  }

  // The person hears of the match at once, and of each change from then on.
  connect(playerId: string, link: Link): void {
    if (!this.has(playerId)) {
      const isRemoved = this.#state.removedIds.includes(playerId);
      link.close(isRemoved ? closeCodes.removed : closeCodes.left);
      return;
    }
    const wasPaused = !this.#connections.isAnyoneOnline;
    this.#connections.add(playerId, link);
    if (wasPaused) {
      this.#restartStep();
    }
    this.#tellAll();
  }

  disconnect(playerId: string, link: Link): void {
    if (this.#connections.remove(playerId, link)) {
      this.#pauseIfEmpty();
      this.#tellAll();
    }
  }

  // The server stops. The match goes on from what is saved.
  async stop(): Promise<void> {
    if (!this.#connections.isAnyoneOnline) {
      return;
    }
    this.#connections.closeAll(closeCodes.restarting);
    this.#stopCountdowns();
    await this.#inTurn(async () => this.#noteActivity());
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
      if (this.has(playerId)) {
        return;
      }
      if (people.length >= seatColors.length) {
        throw new AppError('MATCH_FULL', 'This game is full', 409);
      }
      await this.#save(async (transaction) => {
        await requireNoOpenMatch(transaction, playerId);
        await transaction
          .insert(matchPlayers)
          .values({ matchId: this.id, playerId });
        return { people: [...people, { color: null, name, playerId }] };
      });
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
      await this.#save(async (transaction) => {
        await transaction
          .update(matchPlayers)
          .set({ color })
          .where(this.#recordsOf(playerId));
        return {
          people: people.map((other) =>
            other === person ? { ...other, color } : other,
          ),
        };
      });
    });
  }

  async start(playerId: string): Promise<void> {
    return this.#inTurn(async () => {
      const { hostId, people, status } = this.#state;
      const isReady =
        status === 'lobby' &&
        playerId === hostId &&
        people.length >= 2 &&
        people.every((person) => person.color !== null);
      if (isReady) {
        const match = startMatch(seatsFor(people));
        await this.#advance(resumeTurn(match), { code: null });
        this.#context.logger.info({ matchId: this.id }, 'A match started');
      }
    });
  }

  async roll(playerId: string, version: number): Promise<void> {
    return this.#inTurn(async () => {
      const turn = this.#turnDue(playerId, version, 'waitingForRoll');
      if (turn) {
        await this.#advance(startRoll(turn));
      }
    });
  }

  async move(playerId: string, version: number, token: number): Promise<void> {
    return this.#inTurn(async () => {
      const turn = this.#turnDue(playerId, version, 'waitingForToken');
      if (turn && legalMoves(turn.match).has(token)) {
        await this.#advance(startMove(turn, token));
      }
    });
  }

  async removePlayer(hostId: string, playerId: string): Promise<void> {
    return this.#inTurn(async () => {
      const { removedIds, status } = this.#state;
      const person = this.#personOf(playerId);
      const isAllowed =
        status !== 'finished' &&
        hostId === this.#state.hostId &&
        hostId !== playerId;
      if (!isAllowed || !person) {
        return;
      }
      await this.#save(
        async (transaction) => {
          await transaction
            .update(matchPlayers)
            .set({ removedAt: new Date() })
            .where(this.#recordsOf(playerId));
          return {
            ...this.#without(person),
            removedIds: [...removedIds, playerId],
          };
        },
        { isNewStep: this.#isTurnOf(person) },
      );
      this.#drop(playerId, closeCodes.removed);
    });
  }

  // For good. The last person to go takes the match with them, and so does the host of a lobby.
  async leave(
    playerId: string,
    closeCode: number = closeCodes.left,
  ): Promise<void> {
    return this.#inTurn(async () => {
      const { hostId, people, status } = this.#state;
      const person = this.#personOf(playerId);
      if (!person) {
        return;
      }
      const isLobbyOver = status === 'lobby' && playerId === hostId;
      if (people.length === 1 || isLobbyOver) {
        await this.#context.database
          .delete(matches)
          .where(eq(matches.id, this.id));
        this.#connections.drop(playerId, closeCode);
        // To the others the game has ended, whatever took their host.
        this.#connections.closeAll(closeCodes.left);
        this.#forget();
        return;
      }
      await this.#save(
        async (transaction) => {
          await transaction
            .delete(matchPlayers)
            .where(this.#recordsOf(playerId));
          const nextHost =
            hostId === playerId
              ? personAfter(people, playerId, (other) =>
                  this.#connections.has(other),
                )
              : undefined;
          return { ...this.#without(person), hostId: nextHost ?? hostId };
        },
        { isNewStep: this.#isTurnOf(person) },
      );
      this.#drop(playerId, closeCode);
    });
  }

  // Those online go back to a lobby with a new code. The others are no longer in it.
  async playAgain(playerId: string): Promise<void> {
    return this.#inTurn(async () => {
      const { hostId, people, status } = this.#state;
      // Read before the save waits for anything, as a socket can close meanwhile. A host who is gone starts nothing.
      const online = people
        .map((person) => person.playerId)
        .filter((other) => this.#connections.has(other));
      const isAllowed =
        status === 'finished' && playerId === hostId && online.includes(hostId);
      if (!isAllowed) {
        return;
      }
      await this.#save(
        async (transaction) => {
          const busy = await lockedBusyPlayers(transaction, online);
          if (busy.includes(hostId)) {
            throw inAMatch();
          }
          const staying = people.filter(
            (person) =>
              online.includes(person.playerId) &&
              !busy.includes(person.playerId),
          );
          const leaving = people
            .filter((person) => !staying.includes(person))
            .map((person) => person.playerId);
          await transaction
            .delete(matchPlayers)
            .where(
              and(
                eq(matchPlayers.matchId, this.id),
                inArray(matchPlayers.playerId, leaving),
              ),
            );
          return {
            code: await freeCode(transaction),
            people: staying,
            status: 'lobby',
            turn: null,
          };
        },
        { isNewStep: true },
      );
      for (const person of people) {
        if (!this.has(person.playerId)) {
          this.#drop(person.playerId, closeCodes.left);
        }
      }
    });
  }

  // The new name is already saved with the profile.
  async rename(playerId: string, name: string): Promise<void> {
    return this.#inTurn(() => {
      this.#state = {
        ...this.#state,
        people: this.#state.people.map((person) =>
          person.playerId === playerId ? { ...person, name } : person,
        ),
      };
      this.#tellAll();
    });
  }

  // Deletes a match that nobody is in and that had no activity since [before].
  async expire(before: Date): Promise<void> {
    return this.#inTurn(async () => {
      if (this.#connections.isAnyoneOnline) {
        return;
      }
      const deleted = await this.#context.database
        .delete(matches)
        .where(and(eq(matches.id, this.id), lt(matches.lastActiveAt, before)))
        .returning({ id: matches.id });
      if (deleted.length > 0) {
        this.#forget();
      }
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

  #recordsOf(playerId: string) {
    return and(
      eq(matchPlayers.matchId, this.id),
      eq(matchPlayers.playerId, playerId),
    );
  }

  // The turn, when it waits for this tap of this person.
  #turnDue(
    playerId: string,
    version: number,
    phase: TurnPhase,
  ): Turn | undefined {
    const { turn } = this.#state;
    const isDue =
      version === this.#state.version &&
      turn?.phase === phase &&
      turn.waitMs === null &&
      activeSeat(turn.match).color === this.#personOf(playerId)?.color;
    return isDue ? turn : undefined;
  }

  #isTurnOf({ color }: Person): boolean {
    const { status, turn } = this.#state;
    return (
      status === 'playing' &&
      turn !== null &&
      activeSeat(turn.match).color === color
    );
  }

  // The match without [person]. A bot takes their seat, unless it already has its place.
  #without(person: Person): Pick<LiveState, 'people' | 'turn'> {
    const { turn } = this.#state;
    const people = this.#state.people.filter((other) => other !== person);
    const seats = (turn?.after ?? turn?.match)?.seats ?? [];
    const seat = seats.find((other) => other.color === person.color);
    if (!turn || seat?.rank !== null) {
      return { people, turn };
    }
    const taken = seats
      .filter((other) => other !== seat)
      .map((other) => other.displayName);
    return {
      people,
      turn: giveTurnSeatToBot(turn, seat.color, freeBotName(taken)),
    };
  }

  async #advance(turn: Turn, change: Partial<LiveState> = {}): Promise<void> {
    const isOver = turn.phase === 'gameOver';
    await this.#save(
      () => ({
        ...change,
        status: isOver ? 'finished' : 'playing',
        turn,
      }),
      { isNewStep: true },
    );
    if (isOver) {
      this.#context.logger.info({ matchId: this.id }, 'A match ended');
    }
  }

  // [write] saves what else belongs to the change, and gives the change. A failed save changes nothing and tells nobody.
  async #save(
    write: (
      transaction: Database,
    ) => Partial<LiveState> | Promise<Partial<LiveState>>,
    { isNewStep = false } = {},
  ): Promise<void> {
    const { version } = this.#state;
    const next = await this.#context.database.transaction(
      async (transaction) => {
        const changed = {
          ...this.#state,
          ...(await write(transaction)),
          version: version + 1,
        };
        const { code, hostId, status, turn } = changed;
        savedRecord(
          await transaction
            .update(matches)
            .set({
              code,
              hostId,
              lastActiveAt: new Date(),
              // A roll or move under way is saved as done, so a restart never gives a new one.
              state: turn && (turn.after ?? turn.match),
              status,
              version: changed.version,
            })
            .where(and(eq(matches.id, this.id), eq(matches.version, version)))
            .returning({ id: matches.id }),
        );
        return changed;
      },
    );
    this.#state = next;
    if (isNewStep) {
      this.#restartStep();
    }
    this.#tellAll();
  }

  // Gives the step under way, or the person, its full time.
  #restartStep(): void {
    const { turn } = this.#state;
    this.#turnCountdown.stop();
    if (turn && turn.phase !== 'gameOver' && this.#connections.isAnyoneOnline) {
      this.#schedule(this.#turnCountdown, turn.waitMs ?? tapTimeMs, async () =>
        this.#endStep(),
      );
    }
  }

  // The step had its time, or the person theirs.
  async #endStep(): Promise<void> {
    const { turn } = this.#state;
    if (turn) {
      await this.#advance(
        nextTurn(turn.waitMs === null ? { ...turn, isBotPlaying: true } : turn),
      );
    }
  }

  #watchHost(): void {
    const isAway =
      this.#connections.isAnyoneOnline &&
      !this.#connections.has(this.#state.hostId);
    if (!isAway) {
      this.#hostCountdown.stop();
    } else if (!this.#hostCountdown.isRunning) {
      this.#schedule(this.#hostCountdown, hostGraceMs, async () =>
        this.#passHost(),
      );
    }
  }

  async #passHost(): Promise<void> {
    const { hostId, people } = this.#state;
    const next = personAfter(people, hostId, (other) =>
      this.#connections.has(other),
    );
    if (next !== undefined) {
      await this.#save(() => ({ hostId: next }));
    }
  }

  // Runs [action] after [ms], in its turn, and again a little later if it fails.
  #schedule(
    countdown: Countdown,
    ms: number,
    action: () => Promise<void>,
  ): void {
    countdown.start(ms, (isCurrent) => {
      void this.#inTurn(async () => {
        if (isCurrent()) {
          await action();
        }
      }).catch((error: unknown) => {
        this.#context.logger.error({ error }, 'A timed step failed');
        if (isCurrent()) {
          this.#schedule(countdown, retryMs, action);
        }
      });
    });
  }

  #drop(playerId: string, closeCode: number): void {
    this.#connections.drop(playerId, closeCode);
    this.#pauseIfEmpty();
    this.#tellAll();
  }

  // With nobody online the match stands still, and its 24 hours start.
  #pauseIfEmpty(): void {
    if (this.#connections.isAnyoneOnline) {
      return;
    }
    this.#stopCountdowns();
    void this.#inTurn(async () => this.#noteActivity()).catch(
      (error: unknown) => {
        this.#context.logger.error({ error }, 'A match was not saved');
      },
    );
  }

  async #noteActivity(): Promise<void> {
    await this.#context.database
      .update(matches)
      .set({ lastActiveAt: new Date() })
      .where(eq(matches.id, this.id));
  }

  #stopCountdowns(): void {
    this.#turnCountdown.stop();
    this.#hostCountdown.stop();
  }

  // The match is deleted.
  #forget(): void {
    this.#stopCountdowns();
    this.#state = { ...this.#state, code: null, people: [] };
    this.#context.onDeleted();
  }

  #message(): ServerMessage {
    const { code, hostId, turn, version } = this.#state;
    const people = this.#state.people.map((person) => ({
      ...person,
      isOnline: this.#connections.has(person.playerId),
    }));
    if (!turn) {
      return { code, hostId, people, type: 'lobby' };
    }
    const { waitMs, ...shown } = turn;
    const { leftMs } = this.#turnCountdown;
    const isTapDue = waitMs === null && turn.phase !== 'gameOver';
    return {
      ...shown,
      hostId,
      people,
      timeLeftMs: isTapDue ? leftMs : null,
      type: 'turn',
      version,
      waitMs: waitMs === null ? null : leftMs,
    };
  }

  #tellAll(): void {
    this.#watchHost();
    this.#connections.send(this.#message());
  }
}
