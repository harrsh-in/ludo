ALTER TABLE "players" RENAME COLUMN "google_subject" TO "play_games_id";--> statement-breakpoint
ALTER TABLE "players" DROP CONSTRAINT "players_google_subject_unique";--> statement-breakpoint
ALTER TABLE "players" ADD CONSTRAINT "players_play_games_id_unique" UNIQUE("play_games_id");