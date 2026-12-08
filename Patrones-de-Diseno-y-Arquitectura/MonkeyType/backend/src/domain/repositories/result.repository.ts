export interface SaveTypingResultInput {
  userId: string;
  wpm: number;
  accuracy: number;
  time: number;
  words: number;
  errorCount: number;
}

export interface TypingResultRead {
  id: string;
  userId: string;
  wpm: number;
  accuracy: number;
  time: number;
  words: number;
  errorCount: number;
  createdAt?: Date;
}

export interface LeaderboardEntry {
  wpm: number;
  accuracy: number;
  time: number;
  words: number;
  createdAt: Date | null;
  userName: string;
}

export interface UserTypingStats {
  totalGames: number;
  bestWpm: number;
  avgWpm: number;
  avgAccuracy: number;
}

export interface SaveTypingResultResponse {
  message: string;
  result: TypingResultRead;
}

export interface ResultRepository {
  save(input: SaveTypingResultInput): Promise<SaveTypingResultResponse>;
  findByUserId(userId: string, limit: number): Promise<TypingResultRead[]>;
  leaderboard(limit: number): Promise<LeaderboardEntry[]>;
  getUserStats(userId: string): Promise<UserTypingStats>;
}
