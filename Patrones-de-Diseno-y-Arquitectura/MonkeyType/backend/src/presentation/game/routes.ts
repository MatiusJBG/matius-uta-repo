import { Router } from "express";
import {
  GetLeaderboardUseCase,
  GetMyStatsUseCase,
  SaveResultUseCase,
} from "../../domain";
import { ResultRepositoryImpl } from "../../infrastructure";
import { GameController } from "./controller";
import { AuthMiddleware } from "../middlewares/auth.middleware";

export class GameRoutes {

    static get routes(): Router {
        const router = Router();

        const resultRepository = new ResultRepositoryImpl();
        const saveResultUseCase = new SaveResultUseCase(resultRepository);
        const getLeaderboardUseCase = new GetLeaderboardUseCase(resultRepository);
        const getMyStatsUseCase = new GetMyStatsUseCase(resultRepository);

        const controller = new GameController(
            saveResultUseCase,
            getLeaderboardUseCase,
            getMyStatsUseCase,
        );

        router.post('/result', [AuthMiddleware.validateJWT], controller.saveResult);
        router.get('/leaderboard', [AuthMiddleware.validateJWT], controller.getLeaderboard);
        router.get('/my-stats', [AuthMiddleware.validateJWT], controller.getMyStats);

        return router;
    }
}
