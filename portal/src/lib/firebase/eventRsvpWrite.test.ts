import { describe, expect, it } from "vitest";
import {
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
