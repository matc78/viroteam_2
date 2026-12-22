import { describe, expect, it } from "vitest";
import { Timestamp } from "firebase/firestore";
import { parseClubEvent } from "./eventParsing";

const base = {
  type: "training",
  title: "Entraînement",
  date: Timestamp.fromDate(new Date(Date.UTC(2026, 11, 22))),
  dateId: "20261222",
};

describe("parseClubEvent et l'exemple du guide", () => {
  it("ignore l'événement d'exemple du guide de lancement", () => {
    expect(parseClubEvent("e1", { ...base, guideExample: true })).toBeNull();
  });

  it("parse un événement ordinaire", () => {
    expect(parseClubEvent("e1", base)).not.toBeNull();
  });
});
