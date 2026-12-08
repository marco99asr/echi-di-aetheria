export type LeaderboardCategory =
  | "LEVEL"
  | "MONOLITHS_DESTROYED"
  | "GUILD_WAR_WINS"
  | "RIFT_WAR_HONOR";

export interface LeaderboardEntry {
  entityId: string;
  name: string;
  score: number;
}

export interface AchievementDef {
  id: string;
  name: string;
  titleReward: string;
  category: LeaderboardCategory;
  threshold: number;
}

export const DEFAULT_ACHIEVEMENTS: readonly AchievementDef[] = [
  {
    id: "ach_monolith_breaker",
    name: "Spezzamonoliti",
    titleReward: "Flagello dei Monoliti",
    category: "MONOLITHS_DESTROYED",
    threshold: 10,
  },
  {
    id: "ach_level_50",
    name: "Veterano di Aetheria",
    titleReward: "Campione dei Regni",
    category: "LEVEL",
    threshold: 50,
  },
  {
    id: "ach_rift_hero",
    name: "Eroe della Fenditura",
    titleReward: "Conquistatore dei Bastioni",
    category: "RIFT_WAR_HONOR",
    threshold: 1000,
  },
] as const;

export class LeaderboardAndAchievementService {
  private readonly boards = new Map<LeaderboardCategory, Map<string, LeaderboardEntry>>();
  private readonly unlockedAchievements = new Map<string, Set<string>>();

  constructor(private readonly achievements: readonly AchievementDef[] = DEFAULT_ACHIEVEMENTS) {}

  recordScore(
    category: LeaderboardCategory,
    entityId: string,
    name: string,
    score: number,
    mode: "SET" | "ADD" = "ADD"
  ): { newScore: number; newlyUnlocked: AchievementDef[] } {
    let board = this.boards.get(category);
    if (!board) {
      board = new Map();
      this.boards.set(category, board);
    }

    const prev = board.get(entityId)?.score ?? 0;
    const newScore = mode === "SET" ? Math.max(prev, score) : prev + score;
    board.set(entityId, { entityId, name, score: newScore });

    let unlocked = this.unlockedAchievements.get(entityId);
    if (!unlocked) {
      unlocked = new Set();
      this.unlockedAchievements.set(entityId, unlocked);
    }

    const newlyUnlocked: AchievementDef[] = [];
    for (const ach of this.achievements) {
      if (ach.category === category && newScore >= ach.threshold && !unlocked.has(ach.id)) {
        unlocked.add(ach.id);
        newlyUnlocked.push(ach);
      }
    }

    return { newScore, newlyUnlocked };
  }

  getTop(category: LeaderboardCategory, limit: number = 20): LeaderboardEntry[] {
    const board = this.boards.get(category);
    if (!board) return [];
    return Array.from(board.values())
      .sort((a, b) => b.score - a.score)
      .slice(0, limit);
  }

  getUnlockedAchievements(entityId: string): string[] {
    return Array.from(this.unlockedAchievements.get(entityId) ?? []);
  }
}
