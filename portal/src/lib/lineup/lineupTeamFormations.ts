import { p, type LineupFormation } from "./lineupFormationTypes";

/** Formations de rugby, de hand et de basket : mêmes ids et cases que l'app. */
export const RUGBY_FORMATIONS: LineupFormation[] = [
  {
    id: "rugby15",
    sport: "rugby",
    positions: [
      p(1, "rugbyLooseheadProp", 0.3, 0.09, 1),
      p(2, "rugbyHooker", 0.5, 0.09, 2),
      p(3, "rugbyTightheadProp", 0.7, 0.09, 3),
      p(4, "rugbyLock", 0.39, 0.23, 4),
      p(5, "rugbyLock", 0.61, 0.23, 5),
      p(6, "rugbyBlindsideFlanker", 0.15, 0.26, 6),
      p(7, "rugbyOpensideFlanker", 0.85, 0.26, 7),
      p(8, "rugbyNumberEight", 0.5, 0.37, 8),
      p(9, "rugbyScrumHalf", 0.33, 0.5, 9),
      p(10, "rugbyFlyHalf", 0.67, 0.52, 10),
      p(11, "rugbyLeftWing", 0.1, 0.68, 11),
      p(12, "rugbyInsideCentre", 0.37, 0.66, 12),
      p(13, "rugbyOutsideCentre", 0.63, 0.66, 13),
      p(14, "rugbyRightWing", 0.9, 0.68, 14),
      p(15, "rugbyFullback", 0.5, 0.86, 15),
    ],
  },
  {
    id: "rugby7",
    sport: "rugby",
    positions: [
      p(1, "rugbyLooseheadProp", 0.28, 0.15, 1),
      p(2, "rugbyHooker", 0.5, 0.15, 2),
      p(3, "rugbyTightheadProp", 0.72, 0.15, 3),
      p(4, "rugbyScrumHalf", 0.4, 0.4, 4),
      p(5, "rugbyFlyHalf", 0.62, 0.52, 5),
      p(6, "rugbyInsideCentre", 0.3, 0.66, 6),
      p(7, "rugbyRightWing", 0.8, 0.74, 7),
    ],
  },
];

export const HANDBALL_FORMATIONS: LineupFormation[] = [
  {
    id: "hand7",
    sport: "handball",
    positions: [
      p(1, "handGoalkeeper", 0.5, 0.88),
      p(2, "handLeftWing", 0.1, 0.22),
      p(3, "handLeftBack", 0.26, 0.5),
      p(4, "handCentreBack", 0.5, 0.58),
      p(5, "handRightBack", 0.74, 0.5),
      p(6, "handRightWing", 0.9, 0.22),
      p(7, "handPivot", 0.5, 0.24),
    ],
  },
  {
    id: "hand7_2piv",
    sport: "handball",
    positions: [
      p(1, "handGoalkeeper", 0.5, 0.88),
      p(2, "handLeftWing", 0.1, 0.22),
      p(3, "handLeftBack", 0.3, 0.52),
      p(4, "handPivot", 0.37, 0.24),
      p(5, "handRightBack", 0.7, 0.52),
      p(6, "handRightWing", 0.9, 0.22),
      p(7, "handPivot", 0.63, 0.24),
    ],
  },
];

export const BASKETBALL_FORMATIONS: LineupFormation[] = [
  {
    id: "basket5",
    sport: "basketball",
    positions: [
      p(1, "basketPointGuard", 0.5, 0.78),
      p(2, "basketShootingGuard", 0.83, 0.56),
      p(3, "basketSmallForward", 0.17, 0.5),
      p(4, "basketPowerForward", 0.68, 0.27),
      p(5, "basketCenter", 0.34, 0.22),
    ],
  },
  {
    id: "basket5_41",
    sport: "basketball",
    positions: [
      p(1, "basketPointGuard", 0.32, 0.74),
      p(2, "basketShootingGuard", 0.68, 0.74),
      p(3, "basketSmallForward", 0.12, 0.3),
      p(4, "basketPowerForward", 0.88, 0.3),
      p(5, "basketCenter", 0.5, 0.22),
    ],
  },
];
