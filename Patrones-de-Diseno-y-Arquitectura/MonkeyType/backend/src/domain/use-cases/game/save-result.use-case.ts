import { CustomError } from "../../errors/custom.error";
import {
  ResultRepository,
  SaveTypingResultInput,
  SaveTypingResultResponse,
} from "../../repositories/result.repository";

export class SaveResultUseCase {
  constructor(private readonly resultRepository: ResultRepository) {}

  async execute(
    input: Omit<SaveTypingResultInput, "userId"> & { userId: string }
  ): Promise<SaveTypingResultResponse> {
    const { wpm, accuracy, time, words } = input;
    if (wpm == null || accuracy == null || time == null || words == null) {
      throw CustomError.badRequest("Missing required fields");
    }
    return this.resultRepository.save({
      userId: input.userId,
      wpm,
      accuracy,
      time,
      words,
      errorCount: input.errorCount ?? 0,
    });
  }
}
