// A timer that can be started again. What a run queued before that can see that it is no longer wanted. It counts as running until that run asks, so nothing starts it again meanwhile.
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
      onEnd(() => {
        const isCurrent = round === this.#round;
        if (isCurrent) {
          this.#isRunning = false;
        }
        return isCurrent;
      });
    }, ms);
  }

  stop(): void {
    this.#round += 1;
    this.#isRunning = false;
    clearTimeout(this.#timer);
  }
}
