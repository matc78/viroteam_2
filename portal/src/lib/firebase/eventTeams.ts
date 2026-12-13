import {
  collection,
  doc,
  getDoc,
  getDocs,
  limit,
  query,
} from "firebase/firestore";
import { getAppFirestore } from "./app";
import { dedupeInFlight } from "./dedupeInFlight";
import { Collections, Fields } from "./constants";
import {
  parsePermissions,
  primaryBadge,
} from "@/lib/auth/permissions";
import {
  parseSparringIds,
  type PlanningPersonOption,
  type TeamOption,
} from "./eventTypes";

/** Charge les équipes d'un club pour résoudre les libellés. */
export async function loadTeamsForClub(clubId: string): Promise<TeamOption[]> {
  // Appels concurrents (plusieurs loaders d’une page) : une seule requête.
  const teams = await dedupeInFlight(`teams:${clubId}`, () =>
    queryTeamsForClub(clubId),
  );
  return [...teams];
}

async function queryTeamsForClub(clubId: string): Promise<TeamOption[]> {
  const teamsCol = collection(
    getAppFirestore(),
    Collections.clubs,
    clubId,
    Collections.teams,
  );
  const snap = await getDocs(query(teamsCol, limit(80)));
  return snap.docs
    .map((docSnap) => {
      const data = docSnap.data() as Record<string, unknown>;
      const playerIdsRaw = data[Fields.playerIds];
      const coachIdsRaw = data[Fields.coachIds];
      const playerIds = Array.isArray(playerIdsRaw)
        ? playerIdsRaw.map(String)
        : [];
      const coachIds = Array.isArray(coachIdsRaw)
        ? coachIdsRaw.map(String)
        : [];
      const sparringIds = parseSparringIds(data[Fields.sparringIds], playerIds);
      const category =
        typeof data[Fields.category] === "string"
          ? String(data[Fields.category]).trim()
          : "";
      return {
        id: docSnap.id,
        name: String(data[Fields.name] ?? "Équipe"),
        category,
        playerIds,
        coachIds,
        sparringIds,
      };
    })
    .sort((a, b) => a.name.localeCompare(b.name, "fr"));
}

/** Charge les membres du club pour les filtres coach / joueur. */
export async function loadPlanningPeopleForClub(
  clubId: string,
): Promise<PlanningPersonOption[]> {
  const membersCol = collection(
    getAppFirestore(),
    Collections.clubs,
    clubId,
    Collections.members,
  );
  const snap = await getDocs(query(membersCol, limit(300)));
  return snap.docs
    .map((docSnap) => {
      const data = docSnap.data() as Record<string, unknown>;
      const firstName = String(data[Fields.firstName] ?? "").trim();
      const lastName = String(data[Fields.lastName] ?? "").trim();
      const displayName = String(data[Fields.displayName] ?? "").trim();
      const name =
        [firstName, lastName].filter(Boolean).join(" ") ||
        displayName ||
        "Membre";
      // Badge principal de la fiche (regroupement du sélecteur d’invités).
      const badge = primaryBadge({
        permissions: parsePermissions(data[Fields.permissions]),
        coachTeamIds: stringIds(data[Fields.coachTeamIds]),
        teamIds: stringIds(data[Fields.teamIds]),
      });
      const snapshot =
        (data[Fields.snapshot] as Record<string, unknown> | undefined) ?? {};
      const avatarRaw = snapshot[Fields.avatarUrl];
      const avatarUrl =
        typeof avatarRaw === "string" ? avatarRaw.trim() || null : null;
      return {
        id: docSnap.id,
        name,
        badge,
        avatarUrl,
      } satisfies PlanningPersonOption;
    })
    .sort((a, b) => a.name.localeCompare(b.name, "fr"));
}

/** Liste d’ids non vides d’un champ Firestore. */
function stringIds(raw: unknown): string[] {
  return Array.isArray(raw)
    ? raw.filter((id): id is string => typeof id === "string" && id.length > 0)
    : [];
}

/**
 * Charge des équipes par id (un `getDoc` par équipe).
 * Pour un parent : les règles n’autorisent que `teams/{teamId}` avec
 * `teamId ∈ parentTeamIds` — jamais de `getDocs(teams)`.
 * Les équipes absentes ou refusées sont ignorées.
 */
export async function loadTeamsByIds(
  clubId: string,
  teamIds: string[],
): Promise<TeamOption[]> {
  const uniqueIds = [...new Set(teamIds.map(String).filter(Boolean))];
  if (uniqueIds.length === 0) return [];
  const teamsCol = collection(
    getAppFirestore(),
    Collections.clubs,
    clubId,
    Collections.teams,
  );
  const results = await Promise.all(
    uniqueIds.map(async (teamId) => {
      try {
        const snap = await getDoc(doc(teamsCol, teamId));
        if (!snap.exists()) return null;
        const data = snap.data() as Record<string, unknown>;
        const playerIdsRaw = data[Fields.playerIds];
        const coachIdsRaw = data[Fields.coachIds];
        return {
          id: snap.id,
          name: String(data[Fields.name] ?? "Équipe"),
          category:
            typeof data[Fields.category] === "string"
              ? String(data[Fields.category]).trim()
              : "",
          playerIds: Array.isArray(playerIdsRaw) ? playerIdsRaw.map(String) : [],
          coachIds: Array.isArray(coachIdsRaw) ? coachIdsRaw.map(String) : [],
          sparringIds: parseSparringIds(
            data[Fields.sparringIds],
            Array.isArray(playerIdsRaw) ? playerIdsRaw.map(String) : [],
          ),
        } satisfies TeamOption;
      } catch {
        // Équipe non lisible pour ce compte (règles) : on l’ignore.
        return null;
      }
    }),
  );
  return results
    .filter((team): team is TeamOption => team !== null)
    .sort((a, b) => a.name.localeCompare(b.name, "fr"));
}
