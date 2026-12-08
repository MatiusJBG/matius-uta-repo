import {
  LeaderboardEntry,
  ResultRepository,
  TypingResultRead,
} from "../../repositories/result.repository";

export interface LeaderboardView {
  myResults: TypingResultRead[];
  topResults: LeaderboardEntry[];
}

export class GetLeaderboardUseCase {
  constructor(private readonly resultRepository: ResultRepository) {}

  async execute(userId: string): Promise<LeaderboardView> {
    const [myResults, topResults] = await Promise.all([
      this.resultRepository.findByUserId(userId, 10),
      this.resultRepository.leaderboard(10),
    ]);
    return { myResults, topResults };
  }
}
