import type { ReactNode } from "react";
import type { LineupFormation, LineupSport } from "@/lib/lineup/lineupFormations";
import styles from "./LineupPitchSvg.module.css";

/** Largeur du repère SVG ; la hauteur suit le ratio du terrain. */
const VIEW_WIDTH = 700;

/** Ratio largeur/hauteur des terrains entiers (foot, rugby, hand, basket). */
export const LINEUP_PITCH_ASPECT_RATIO = 0.7;

/** Ratio largeur/hauteur du demi-terrain de volley (comme l'app). */
export const LINEUP_VOLLEY_ASPECT_RATIO = 1.5;

/**
 * Rectangle du demi-terrain de volley en fractions du cadre (marges comme le
 * tableau d'entraînement : 10 % en largeur, haut à 8 %, bas à 6 %). Sert à
 * placer les zones 4-3-2 / 5-6-1 dans le calque des cases.
 */
export const LINEUP_VOLLEY_COURT_BOUNDS = { left: 0.1, top: 0.08, width: 0.8, height: 0.86 } as const;

type Point = { x: number; y: number };
type Box = { left: number; top: number; right: number; bottom: number };

/** Chemin d'un arc d'ellipse parcouru dans le sens des angles croissants (comme `drawArc`). */
function arcPath(center: Point, rx: number, ry: number, start: number, sweep: number): string {
  const end = start + sweep;
  const from = { x: center.x + rx * Math.cos(start), y: center.y + ry * Math.sin(start) };
  const to = { x: center.x + rx * Math.cos(end), y: center.y + ry * Math.sin(end) };
  const large = Math.abs(sweep) > Math.PI ? 1 : 0;
  return `M${from.x} ${from.y}A${rx} ${ry} 0 ${large} 1 ${to.x} ${to.y}`;
}

/** Arc en pointillés : un arc sur deux parmi 28 segments (comme l'app). */
function dashedArcPaths(center: Point, rx: number, ry: number, start: number, sweep: number): string[] {
  const segments = 28;
  const step = sweep / segments;
  const paths: string[] = [];
  for (let i = 0; i < segments; i += 2) {
    paths.push(arcPath(center, rx, ry, start + i * step, step));
  }
  return paths;
}

/** Rectangle SVG (`<rect>`) à partir de deux coins quelconques. */
function RectLine({ from, to, strokeWidth }: { from: Point; to: Point; strokeWidth: number }) {
  return (
    <rect
      className={styles.line}
      x={Math.min(from.x, to.x)}
      y={Math.min(from.y, to.y)}
      width={Math.abs(to.x - from.x)}
      height={Math.abs(to.y - from.y)}
      strokeWidth={strokeWidth}
    />
  );
}

/** Tracé du terrain pour foot, rugby, hand et basket (lignes simplifiées, sans cotes). */
function PitchLines({ sport, field, width }: { sport: LineupSport; field: Box; width: number }) {
  const w = field.right - field.left;
  const h = field.bottom - field.top;
  const cx = field.left + w / 2;
  const cy = field.top + h / 2;
  const middle = (
    <line className={styles.line} x1={field.left} x2={field.right} y1={cy} y2={cy} strokeWidth={width} />
  );
  const ends: { y: number; sign: 1 | -1; top: boolean }[] = [
    { y: field.top, sign: 1, top: true },
    { y: field.bottom, sign: -1, top: false },
  ];

  switch (sport) {
    case "football":
      return (
        <>
          {middle}
          <circle className={styles.line} cx={cx} cy={cy} r={w * 0.14} strokeWidth={width} />
          <circle className={styles.dot} cx={cx} cy={cy} r={width * 1.4} />
          {ends.map(({ y, sign, top }) => {
            const boxDepth = h * 0.15;
            const arcRadius = w * 0.12;
            return (
              <g key={top ? "top" : "bottom"}>
                <RectLine
                  from={{ x: cx - (w * 0.56) / 2, y }}
                  to={{ x: cx + (w * 0.56) / 2, y: y + sign * boxDepth }}
                  strokeWidth={width}
                />
                <RectLine
                  from={{ x: cx - (w * 0.26) / 2, y }}
                  to={{ x: cx + (w * 0.26) / 2, y: y + sign * h * 0.055 }}
                  strokeWidth={width}
                />
                <path
                  className={styles.line}
                  strokeWidth={width}
                  d={arcPath(
                    { x: cx, y: y + sign * (boxDepth - arcRadius * 0.55) },
                    arcRadius,
                    arcRadius,
                    top ? 0.55 : Math.PI + 0.55,
                    Math.PI - 1.1,
                  )}
                />
              </g>
            );
          })}
        </>
      );
    case "rugby": {
      const inGoal = h * 0.06;
      const top = field.top + inGoal;
      const bottom = field.bottom - inGoal;
      const playing = bottom - top;
      const horizontal = (y: number, key: string, dashed = false) => (
        <line
          key={key}
          className={styles.line}
          x1={field.left}
          x2={field.right}
          y1={y}
          y2={y}
          strokeWidth={width}
          strokeDasharray={dashed ? `${width * 4} ${width * 3.5}` : undefined}
        />
      );
      const half = w * 0.06;
      return (
        <>
          {[top, bottom, top + playing / 2, top + playing * 0.22, top + playing * 0.78].map((y) =>
            horizontal(y, `solid-${y}`),
          )}
          {[0.4, 0.6].map((ratio) => horizontal(top + playing * ratio, `dash-${ratio}`, true))}
          {[top, bottom].map((y) => (
            <line
              key={`post-${y}`}
              className={styles.line}
              x1={cx - half}
              x2={cx + half}
              y1={y}
              y2={y}
              strokeWidth={width * 2}
            />
          ))}
        </>
      );
    }
    case "handball":
      return (
        <>
          {middle}
          {ends.map(({ y, top }) => {
            const start = top ? 0 : Math.PI;
            const center = { x: cx, y };
            return (
              <g key={top ? "top" : "bottom"}>
                <path
                  className={styles.line}
                  strokeWidth={width}
                  d={arcPath(center, w * 0.36, h * 0.15, start, Math.PI)}
                />
                {dashedArcPaths(center, w * 0.49, h * 0.23, start, Math.PI).map((d) => (
                  <path key={d} className={styles.line} strokeWidth={width} d={d} />
                ))}
              </g>
            );
          })}
        </>
      );
    case "basketball":
      return (
        <>
          {middle}
          <circle className={styles.line} cx={cx} cy={cy} r={w * 0.13} strokeWidth={width} />
          {ends.map(({ y, sign, top }) => (
            <g key={top ? "top" : "bottom"}>
              <RectLine
                from={{ x: cx - (w * 0.32) / 2, y }}
                to={{ x: cx + (w * 0.32) / 2, y: y + sign * h * 0.2 }}
                strokeWidth={width}
              />
              <path
                className={styles.line}
                strokeWidth={width}
                d={arcPath({ x: cx, y }, w * 0.44, h * 0.25, top ? 0 : Math.PI, Math.PI)}
              />
              <circle
                className={styles.line}
                cx={cx}
                cy={y + sign * h * 0.035}
                r={w * 0.025}
                strokeWidth={width}
              />
            </g>
          ))}
        </>
      );
    case "volleyball":
      return null;
  }
}

/** Terrain entier vu de dessus, but adverse en haut. */
function FullPitch({ sport, compact }: { sport: LineupSport; compact: boolean }) {
  const height = VIEW_WIDTH / LINEUP_PITCH_ASPECT_RATIO;
  const grass = sport === "football" || sport === "rugby";
  // Trait épaissi sur le mini-terrain pour rester lisible une fois réduit.
  const lineWidth = compact ? 8 : 3;
  const inset = Math.min(VIEW_WIDTH, height) * 0.04;
  const field: Box = { left: inset, top: inset, right: VIEW_WIDTH - inset, bottom: height - inset };
  const bandHeight = height / 10;
  return (
    <svg
      className={styles.svg}
      viewBox={`0 0 ${VIEW_WIDTH} ${height}`}
      preserveAspectRatio="none"
      aria-hidden="true"
    >
      <rect className={grass ? styles.pitchGrass : styles.pitchWood} width={VIEW_WIDTH} height={height} />
      {grass &&
        [0, 2, 4, 6, 8].map((band) => (
          <rect
            key={band}
            className={styles.stripe}
            data-stripe=""
            y={band * bandHeight}
            width={VIEW_WIDTH}
            height={bandHeight}
          />
        ))}
      <rect
        className={styles.line}
        x={field.left}
        y={field.top}
        width={field.right - field.left}
        height={field.bottom - field.top}
        strokeWidth={lineWidth}
      />
      <PitchLines sport={sport} field={field} width={lineWidth} />
    </svg>
  );
}

/** Demi-terrain de volley : filet en haut, ligne des 3 m (mêmes proportions que le tableau d'entraînement). */
function VolleyHalfCourt({ compact }: { compact: boolean }) {
  const width = 1000;
  const height = width / LINEUP_VOLLEY_ASPECT_RATIO;
  const marginX = width * 0.1;
  const top = height * 0.08;
  const bottom = height - height * 0.06;
  const left = marginX;
  const right = width - marginX;
  const lineWidth = Math.max(1, width * 0.006) * (compact ? 1.6 : 1);
  const netWidth = Math.max(2, width * 0.012) * (compact ? 1.6 : 1);
  const attackY = top + ((bottom - top) * 3) / 9;
  return (
    <svg className={styles.svg} viewBox={`0 0 ${width} ${height}`} preserveAspectRatio="none" aria-hidden="true">
      <rect className={styles.courtFloor} width={width} height={height} />
      <rect
        className={styles.courtSurface}
        x={left}
        y={top}
        width={right - left}
        height={bottom - top}
        strokeWidth={lineWidth}
      />
      <line
        className={styles.courtLine}
        data-attack-line=""
        x1={left}
        x2={right}
        y1={attackY}
        y2={attackY}
        strokeWidth={lineWidth}
      />
      <line
        className={styles.courtNet}
        data-net=""
        x1={left - marginX * 0.4}
        x2={right + marginX * 0.4}
        y1={top}
        y2={top}
        strokeWidth={netWidth}
      />
    </svg>
  );
}

type LineupPitchSvgProps = {
  sport: LineupSport;
  /** Formation affichée (le dessin du terrain ne dépend que du sport). */
  formation: LineupFormation | null;
  /** Mini-terrain de la bibliothèque : traits épaissis, coins réduits. */
  compact?: boolean;
  /** Calque des cases : positionnées en pourcentages du cadre (coordonnées 0..1 converties). */
  children?: ReactNode;
};

/**
 * Terrain de compo dessiné en SVG selon le sport (décoratif, `aria-hidden`).
 * Le cadre garde le ratio du terrain ; `children` est rendu dans un calque
 * superposé de même taille pour les cases cliquables.
 */
export function LineupPitchSvg({ sport, formation, compact = false, children }: LineupPitchSvgProps) {
  const volleyball = sport === "volleyball";
  const aspectRatio = volleyball ? LINEUP_VOLLEY_ASPECT_RATIO : LINEUP_PITCH_ASPECT_RATIO;
  return (
    <div
      className={compact ? `${styles.frame} ${styles.compact}` : styles.frame}
      style={{ aspectRatio }}
      data-sport={sport}
      data-formation={formation?.id}
      data-compact={compact ? "" : undefined}
    >
      {volleyball ? <VolleyHalfCourt compact={compact} /> : <FullPitch sport={sport} compact={compact} />}
      {children === undefined || children === null ? null : <div className={styles.layer}>{children}</div>}
    </div>
  );
}
