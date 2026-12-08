import {
  CustomError,
  LeaderboardEntry,
  ResultRepository,
  SaveTypingResultInput,
  SaveTypingResultResponse,
  TypingResultRead,
  UserTypingStats,
} from "../../domain";
import { ResultModel } from "../persistence/mongodb";

function mapDocumentToRead(document: {
  _id: unknown;
  userId: unknown;
  wpm: number;
  accuracy: number;
  time: number;
  words: number;
  errorCount: number;
  createdAt?: Date;
}): TypingResultRead {
  const baseResult: TypingResultRead = {
    id: String(document._id),
    userId: String(document.userId),
    wpm: document.wpm,
    accuracy: document.accuracy,
    time: document.time,
    words: document.words,
    errorCount: document.errorCount,
  };
  return document.createdAt !== undefined
    ? { ...baseResult, createdAt: document.createdAt }
    : baseResult;
}

export class ResultRepositoryImpl implements ResultRepository {
  async save(input: SaveTypingResultInput): Promise<SaveTypingResultResponse> {
    try {
      const resultDocument = await ResultModel.create({
        userId: input.userId,
        wpm: input.wpm,
        accuracy: input.accuracy,
        time: input.time,
        words: input.words,
        errorCount: input.errorCount,
      });
      return {
        message: "Result saved successfully",
        result: mapDocumentToRead(resultDocument),
      };
    } catch (error) {
      console.error(error);
      throw CustomError.internalServer();
    }
  }

  async findByUserId(
    userId: string,
    limit: number
  ): Promise<TypingResultRead[]> {
    const results = await ResultModel.find({ userId })
      .sort({ wpm: -1 })
      .limit(limit)
      .lean();
    return results.map((result) =>
      mapDocumentToRead({
        _id: result._id,
        userId: result.userId,
        wpm: result.wpm,
        accuracy: result.accuracy,
        time: result.time,
        words: result.words,
        errorCount: result.errorCount,
        createdAt: result.createdAt,
      })
    );
  }

  async leaderboard(limit: number): Promise<LeaderboardEntry[]> {
    const results = await ResultModel.aggregate([
      { $sort: { wpm: -1 } },
      {
        $lookup: {
          from: "users",
          localField: "userId",
          foreignField: "_id",
          as: "user",
        },
      },
      { $unwind: "$user" },
      {
        $project: {
          wpm: 1,
          accuracy: 1,
          time: 1,
          words: 1,
          createdAt: 1,
          "user.name": 1,
        },
      },
      { $limit: limit },
    ]);

    return results.map((result) => ({
      wpm: result.wpm,
      accuracy: result.accuracy,
      time: result.time,
      words: result.words,
      createdAt: result.createdAt ?? null,
      userName: result.user?.name ?? "",
    }));
  }

  async getUserStats(userId: string): Promise<UserTypingStats> {
    const results = await ResultModel.find({ userId }).lean();
    if (results.length === 0) {
      return { totalGames: 0, bestWpm: 0, avgWpm: 0, avgAccuracy: 0 };
    }
    const totalGames = results.length;
    const bestWpm = Math.max(...results.map((result) => result.wpm));
    const averageWpm = Math.round(
      results.reduce((sum, result) => sum + result.wpm, 0) / totalGames
    );
    const averageAccuracy = Math.round(
      results.reduce((sum, result) => sum + result.accuracy, 0) / totalGames
    );
    return { totalGames, bestWpm, avgWpm: averageWpm, avgAccuracy: averageAccuracy };
  }
}
