import { Request, Response } from "express";
import {
  CustomError,
  GetLeaderboardUseCase,
  GetMyStatsUseCase,
  SaveResultUseCase,
} from "../../domain";

export class GameController {

    constructor(
        private readonly saveResultUseCase: SaveResultUseCase,
        private readonly getLeaderboardUseCase: GetLeaderboardUseCase,
        private readonly getMyStatsUseCase: GetMyStatsUseCase,
    ) {}

    private handleError = (error: unknown, response: Response) => {
        if (error instanceof CustomError) {
            return response.status(error.statusCode).json({ error: error.message });
        }
        console.error(error);
        return response.status(500).json({ error: "Internal server error" });
    };

    saveResult = async (request: Request, response: Response) => {
        try {
            const user = (request as { user?: { id: string } }).user;
            if (!user?.id) {
                return response.status(401).json({ error: "Unauthorized" });
            }
            const { wpm, accuracy, time, words, errors } = request.body;
            const resultData = await this.saveResultUseCase.execute({
                userId: user.id,
                wpm,
                accuracy,
                time,
                words,
                errorCount: errors ?? 0,
            });
            return response.json(resultData);
        } catch (error) {
            return this.handleError(error, response);
        }
    };

    getLeaderboard = async (request: Request, response: Response) => {
        try {
            const user = (request as { user?: { id: string } }).user;
            if (!user?.id) {
                return response.status(401).json({ error: "Unauthorized" });
            }
            const leaderboardData = await this.getLeaderboardUseCase.execute(user.id);
            return response.json(leaderboardData);
        } catch (error) {
            return this.handleError(error, response);
        }
    };

    getMyStats = async (request: Request, response: Response) => {
        try {
            const user = (request as { user?: { id: string } }).user;
            if (!user?.id) {
                return response.status(401).json({ error: "Unauthorized" });
            }
            const statsData = await this.getMyStatsUseCase.execute(user.id);
            return response.json(statsData);
        } catch (error) {
            return this.handleError(error, response);
        }
    };
}
