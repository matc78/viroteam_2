import { describe, expect, it, vi } from "vitest";

vi.mock("firebase/firestore", () => ({
  doc: vi.fn(),
  getDoc: vi.fn(),
  updateDoc: vi.fn(),
  serverTimestamp: () => "SERVER_TS",
}));
vi.mock("./app", () => ({
  getAppFirestore: vi.fn(),
  getFirebaseAuth: vi.fn(),
}));

import {
  buildOwnRsvpPatch,
  isFirestorePermissionDenied,
  shouldWriteOwnRsvpDirectly,
} from "./eventRsvpWrite";

describe("shouldWriteOwnRsvpDirectly", () => {
  it("autorise la réponse pour soi (uid = memberId)", () => {
    expect(shouldWriteOwnRsvpDirectly("uid-a", "uid-a")).toBe(true);
  });

  it("refuse parent / staff pour un autre membre", () => {
    expect(shouldWriteOwnRsvpDirectly("uid-parent", "uid-enfant")).toBe(false);
    expect(shouldWriteOwnRsvpDirectly("uid-coach", "uid-joueur")).toBe(false);
  });

  it("refuse sans session", () => {
    expect(shouldWriteOwnRsvpDirectly(null, "uid-a")).toBe(false);
    expect(shouldWriteOwnRsvpDirectly(undefined, "uid-a")).toBe(false);
    expect(shouldWriteOwnRsvpDirectly("", "uid-a")).toBe(false);
  });
});

describe("isFirestorePermissionDenied", () => {
  it("détecte le code Firestore", () => {
    expect(
      isFirestorePermissionDenied(
        Object.assign(new Error("denied"), { code: "permission-denied" }),
      ),
    ).toBe(true);
  });

  it("ignore les autres erreurs", () => {
    expect(isFirestorePermissionDenied(new Error("réseau"))).toBe(false);
    expect(
      isFirestorePermissionDenied(
        Object.assign(new Error("gone"), { code: "not-found" }),
      ),
    ).toBe(false);
  });
});

describe("buildOwnRsvpPatch", () => {
  it("écrit rsvpFirstAt à la première réponse", () => {
    expect(buildOwnRsvpPatch("uid-a", "yes", false)).toEqual({
      "rsvp.uid-a": "yes",
      "rsvpUpdatedAt.uid-a": "SERVER_TS",
      "rsvpFirstAt.uid-a": "SERVER_TS",
    });
  });

  it("ne réécrit pas rsvpFirstAt à la deuxième réponse", () => {
    const patch = buildOwnRsvpPatch("uid-a", "no", true);
    expect(patch).toEqual({
      "rsvp.uid-a": "no",
      "rsvpUpdatedAt.uid-a": "SERVER_TS",
    });
    expect("rsvpFirstAt.uid-a" in patch).toBe(false);
  });
});
