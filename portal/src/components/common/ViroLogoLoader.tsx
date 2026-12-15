"use client";

import { useEffect, useId, useRef } from "react";
import { useLoadingActivity } from "@/lib/ui/loadingActivity";
import styles from "./ViroLogoLoader.module.css";

type ViroLogoLoaderProps = {
  /** Taille totale du loader (carré), défaut 48 comme Flutter. */
  size?: number;
  /** Couleur des pièces ; défaut `--color-primary-900` (brandStrong). */
  color?: string;
  /** Durée d’un cycle assemblage / désassemblage (ms). */
  durationMs?: number;
  /** Libellé accessible. */
  label?: string;
  className?: string;
};

type Piece = {
  points: string;
  center: { x: number; y: number };
  delay: number;
  from: { x: number; y: number };
  rotation: number;
  startScaleX: number;
  startScaleY: number;
};

/** Base vectorielle du logo (même repère que Flutter `ViroLogoLoader`). */
const BASE = 151;

const PIECES: Piece[] = [
  {
    points: "13,11 138,11 131,28 20,28",
    center: { x: 75.5, y: 19.5 },
    delay: 0,
    from: { x: 0, y: -48 },
    rotation: 0,
    startScaleX: 0.7,
    startScaleY: 1,
  },
  {
    points: "67,27 83,27 83,138 68,138 25,41 44,41 66,91",
    center: { x: 54, y: 82.5 },
    delay: 0.05,
    from: { x: 0, y: 54 },
    rotation: 0,
    startScaleX: 1,
    startScaleY: 1,
  },
  {
    points: "125,40 108,40 95,67 95,110",
    center: { x: 110, y: 75 },
    delay: 0.1,
    from: { x: 46, y: -30 },
    rotation: (24 * Math.PI) / 180,
    startScaleX: 0.6,
    startScaleY: 0.6,
  },
];

const ASSEMBLE_END = 0.63 / 1.4;
const HOLD_END = (0.63 + 0.18) / 1.4;
const DISASSEMBLE_END = (0.63 + 0.18 + 0.38) / 1.4;

/** Échantillonne une coordonnée de Bézier cubique (P0=0, P3=1). */
function sampleCurve(t: number, a: number, b: number): number {
  return (
    3 * (1 - t) * (1 - t) * t * a + 3 * (1 - t) * t * t * b + t * t * t
  );
}

/**
 * Courbe Flutter `Cubic(x1,y1,x2,y2)` : résout x(u)=t puis renvoie y(u).
 * Peut dépasser 1 (rebond à l’arrivée).
 */
function cubicCurve(
  t: number,
  x1: number,
  y1: number,
  x2: number,
  y2: number,
): number {
  if (t <= 0) return 0;
  if (t >= 1) return sampleCurve(1, y1, y2);
  let start = 0;
  let end = 1;
  let mid = t;
  for (let i = 0; i < 12; i += 1) {
    const x = sampleCurve(mid, x1, x2);
    if (Math.abs(t - x) < 1e-5) break;
    if (t > x) start = mid;
    else end = mid;
    mid = (start + end) / 2;
  }
  return sampleCurve(mid, y1, y2);
}

const bounce = (t: number) => cubicCurve(t, 0.2, 0.9, 0.25, 1.15);
const easeIn = (t: number) => cubicCurve(t, 0.42, 0, 1, 1);

/** 1 = assemblé, 0 = éloigné (peut > 1 pour le rebond). */
function assemblyAmount(t: number, delay: number): number {
  const p = ((t - delay) % 1 + 1) % 1;
  if (p < ASSEMBLE_END) {
    return bounce(p / ASSEMBLE_END);
  }
  if (p < HOLD_END) return 1;
  if (p < DISASSEMBLE_END) {
    const q = (p - HOLD_END) / (DISASSEMBLE_END - HOLD_END);
    return 1 - easeIn(q);
  }
  return 0;
}

function applyPiece(
  group: SVGGElement,
  piece: Piece,
  t: number,
): void {
  const amount = assemblyAmount(t, piece.delay);
  const away = 1 - amount;
  const opacity = Math.min(1, Math.max(0, amount));
  if (opacity <= 0) {
    group.style.opacity = "0";
    group.style.visibility = "hidden";
    return;
  }
  const tx = piece.center.x + piece.from.x * away;
  const ty = piece.center.y + piece.from.y * away;
  const rotationDeg = (piece.rotation * away * 180) / Math.PI;
  const scaleX = 1 - (1 - piece.startScaleX) * away;
  const scaleY = 1 - (1 - piece.startScaleY) * away;
  group.style.visibility = "visible";
  group.style.opacity = String(opacity);
  group.setAttribute(
    "transform",
    [
      `translate(${tx} ${ty})`,
      `rotate(${rotationDeg})`,
      `scale(${scaleX} ${scaleY})`,
      `translate(${-piece.center.x} ${-piece.center.y})`,
    ].join(" "),
  );
}

/**
 * Loader animé aligné sur Flutter `ViroLogoLoader` : les 3 pièces du logo
 * s’assemblent avec un rebond, tiennent, puis se séparent.
 */
export function ViroLogoLoader({
  size = 48,
  color = "var(--color-primary-900)",
  durationMs = 1400,
  label = "Chargement…",
  className,
}: ViroLogoLoaderProps) {
  const titleId = useId();
  const groupRefs = useRef<Array<SVGGElement | null>>([]);
  const startRef = useRef<number | null>(null);
  const frameRef = useRef(0);

  useEffect(() => {
    const media = window.matchMedia("(prefers-reduced-motion: reduce)");

    const paintAssembled = () => {
      for (let index = 0; index < PIECES.length; index += 1) {
        const group = groupRefs.current[index];
        const piece = PIECES[index];
        if (!group || !piece) continue;
        applyPiece(group, piece, 0.5);
      }
    };

    if (media.matches) {
      paintAssembled();
      return;
    }

    startRef.current = null;
    const tick = (now: number) => {
      if (startRef.current === null) startRef.current = now;
      const elapsed = now - startRef.current;
      const t = (elapsed % durationMs) / durationMs;
      for (let index = 0; index < PIECES.length; index += 1) {
        const group = groupRefs.current[index];
        const piece = PIECES[index];
        if (!group || !piece) continue;
        applyPiece(group, piece, t);
      }
      frameRef.current = window.requestAnimationFrame(tick);
    };

    // Premier paint synchronisé (évite un flash à opacity 0).
    paintAssembled();
    frameRef.current = window.requestAnimationFrame(tick);

    const onMotionChange = () => {
      window.cancelAnimationFrame(frameRef.current);
      startRef.current = null;
      if (media.matches) {
        paintAssembled();
        return;
      }
      frameRef.current = window.requestAnimationFrame(tick);
    };
    media.addEventListener("change", onMotionChange);

    return () => {
      window.cancelAnimationFrame(frameRef.current);
      media.removeEventListener("change", onMotionChange);
    };
  }, [durationMs]);

  return (
    <svg
      className={[styles.root, className ?? ""].filter(Boolean).join(" ")}
      width={size}
      height={size}
      viewBox={`0 0 ${BASE} ${BASE}`}
      role="img"
      aria-labelledby={titleId}
    >
      <title id={titleId}>{label}</title>
      {PIECES.map((piece, index) => (
        <g
          key={piece.points}
          ref={(node) => {
            groupRefs.current[index] = node;
          }}
        >
          <polygon points={piece.points} fill={color} />
        </g>
      ))}
    </svg>
  );
}

type InlineLogoLoaderProps = {
  /** Message accessible (sr-only). */
  message?: string;
  size?: number;
  className?: string;
};

/**
 * Loader seul centré pour panels / dialogs / Suspense (remplace un texte
 * « Chargement… »).
 */
export function InlineLogoLoader({
  message = "Chargement…",
  size = 48,
  className,
}: InlineLogoLoaderProps) {
  useLoadingActivity(true);
  return (
    <div
      className={[styles.inline, className ?? ""].filter(Boolean).join(" ")}
      role="status"
      aria-live="polite"
    >
      <ViroLogoLoader size={size} label={message} />
      <span className="sr-only">{message}</span>
    </div>
  );
}
