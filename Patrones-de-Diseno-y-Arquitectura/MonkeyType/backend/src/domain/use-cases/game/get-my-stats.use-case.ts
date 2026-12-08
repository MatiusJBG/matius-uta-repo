import { ResultRepository, UserTypingStats } from "../../repositories/result.repository";

export class GetMyStatsUseCase {
  constructor(private readonly resultRepository: ResultRepository) {}

  execute(userId: string): Promise<UserTypingStats> {
    return this.resultRepository.getUserStats(userId);
  }
}
