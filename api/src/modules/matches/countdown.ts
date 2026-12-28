// A timer that can be started again. What a run queued before that can see that it is no longer wanted.
export class Countdown {
  #round = 0;
  #timer: NodeJS.Timeout | undefined;
  #endsAt = 0;
  #isRunning = false;

  get isRunning(): boolean {
    return this.#isRunning;
  }

  get leftMs(): number {
    return Math.max(0, this.#endsAt - Date.now());
  }

  start(ms: number, onEnd: (isCurrent: () => boolean) => void): void {
    this.stop();
    const round = this.#round;
    this.#isRunning = true;
    this.#endsAt = Date.now() + ms;
    this.#timer = setTimeout(() => {
      this.#isRunning = false;
      onEnd(() => round === this.#round);
    }, ms);
  }

  stop(): void {
    this.#round += 1;
    this.#isRunning = false;
    clearTimeout(this.#timer);
  }
}
