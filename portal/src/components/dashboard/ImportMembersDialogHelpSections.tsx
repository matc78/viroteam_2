import { membersCsvTemplate } from "@/lib/members/membersCsv";
import dialogStyles from "./DashboardDialog.module.css";
import styles from "./ImportMembersDialog.module.css";

/** Bloc « principe » commun aux onglets CSV et Excel. */
function ImportPrincipleBlock() {
  return (
    <p className={styles.principle} role="note">
      Principe : en cas de conflit, le fichier importé l’emporte sur ce qui
      existe déjà dans le club (membres et équipes). Les données du fichier
      mettent à jour la base ; elles ne sont pas ignorées.
    </p>
  );
}

/** Liste des catégories autorisées pour le club. */
function ImportCategoriesBlock({
  sport,
  allowedCategories,
}: {
  sport: string;
  allowedCategories: string[];
}) {
  return (
    <>
      <p className={styles.categoriesLabel}>
        Catégories autorisées pour ce club ({sport || "sport"}) :
      </p>
      <p className={styles.categories}>{allowedCategories.join(" · ")}</p>
    </>
  );
}

/** Onglet CSV : format attendu, consignes et modèle. */
export function CsvImportHelpSection({
  sport,
  allowedCategories,
  categoryExample,
  onDownloadCsvTemplate,
}: {
  sport: string;
  allowedCategories: string[];
  categoryExample: string;
  onDownloadCsvTemplate: () => void;
}) {
  return (
    <section
      className={styles.help}
      aria-labelledby="import-help-csv-title"
    >
      <h3 id="import-help-csv-title" className={styles.helpTitle}>
        Format CSV attendu
      </h3>
      <ImportPrincipleBlock />
      <p className={styles.lead}>
        Colonnes :{" "}
        <code className={styles.code}>
          firstName, lastName, role, email, license, team, category
        </code>
        . Séparateur <code className={styles.code}>,</code> ou{" "}
        <code className={styles.code}>;</code>. UTF-8 recommandé
        (Excel OK avec BOM).
      </p>
      <ul className={styles.helpList}>
        <li>
          <strong>email</strong> : optionnel. Recommandé pour inviter
          plus tard (Activation). S’il est renseigné, il doit être
          valide ; seule cette adresse pourra accepter l’invitation.
          Un même e-mail ne peut pas apparaître sur deux lignes. Sans
          e-mail → fiche club seule, pas d’invitation créée.
        </li>
        <li>
          <strong>role</strong> :{" "}
          <code className={styles.code}>player</code>,{" "}
          <code className={styles.code}>coach</code> ou{" "}
          <code className={styles.code}>admin</code> (alias FR :
          joueur, entraîneur, administrateur). <strong>coach</strong>{" "}
          : coach de l’équipe de la ligne, sans droit particulier.
        </li>
        <li>
          <strong>team</strong> vide → membre hors équipe. Si rempli,{" "}
          <strong>category</strong> est obligatoire et doit être une
          valeur de la liste ci-dessous.
        </li>
        <li>
          Une équipe nommée dans le CSV mais{" "}
          <strong>pas encore dans le club</strong> est créée. Si ce
          nom existe déjà dans le club, le fichier met à jour la
          catégorie et ajoute les joueurs/coachs (sans retirer les
          autres membres déjà dans l’équipe).
        </li>
        <li>
          Membre déjà présent <strong>dans le club</strong> (même
          prénom + nom) : le fichier met à jour e-mail (si pas
          encore inscrit), licence et équipe. Ses droits ne changent
          pas : la colonne <strong>role</strong> n’attribue le droit
          Administrateur qu’aux nouvelles fiches.
        </li>
        <li>
          <strong>admin</strong> : reçoit le droit Administrateur
          (nouveaux membres uniquement, et seulement si vous êtes
          vous-même administrateur ; sinon la fiche est créée sans
          droit et le rapport vous le signale). Même avec une colonne team, il n’est pas
          rattaché automatiquement — ajoutez-le ensuite manuellement
          dans Équipes si besoin.
        </li>
        <li>
          L’export CSV du tableau n’est pas le même format que
          l’import (ne réimportez pas un export brut).
        </li>
      </ul>
      <ImportCategoriesBlock sport={sport} allowedCategories={allowedCategories} />
      <pre className={styles.example} aria-label="Exemple CSV">
        {membersCsvTemplate({ categoryExample })}
      </pre>
      <div className={styles.templateActions}>
        <button
          type="button"
          className={styles.templateButtonCsv}
          onClick={onDownloadCsvTemplate}
        >
          Télécharger le modèle CSV
        </button>
      </div>
    </section>
  );
}

/** Onglet Excel : format attendu, consignes et modèle. */
export function ExcelImportHelpSection({
  sport,
  allowedCategories,
  categoryExample,
  onDownloadExcelTemplate,
}: {
  sport: string;
  allowedCategories: string[];
  categoryExample: string;
  onDownloadExcelTemplate: () => void;
}) {
  return (
    <section
      className={styles.help}
      aria-labelledby="import-help-excel-title"
    >
      <h3 id="import-help-excel-title" className={styles.helpTitle}>
        Format Excel attendu
      </h3>
      <ImportPrincipleBlock />
      <ol className={styles.helpSteps}>
        <li>
          Téléchargez le modèle Excel ci-dessous (ou créez un
          classeur vide).
        </li>
        <li>
          Remplissez <strong>uniquement la 1ʳᵉ feuille</strong> du
          fichier. Les autres feuilles sont ignorées.
        </li>
        <li>
          La <strong>première ligne</strong> doit contenir exactement
          ces en-têtes (dans cet ordre recommandé) :{" "}
          <code className={styles.code}>firstName</code>,{" "}
          <code className={styles.code}>lastName</code>,{" "}
          <code className={styles.code}>role</code>,{" "}
          <code className={styles.code}>email</code>,{" "}
          <code className={styles.code}>license</code>,{" "}
          <code className={styles.code}>team</code>,{" "}
          <code className={styles.code}>category</code>.
        </li>
        <li>
          Une ligne = un membre. Pas de cellules fusionnées, pas de
          titre au-dessus des en-têtes, pas de lignes vides au milieu.
        </li>
        <li>
          <strong>email</strong> optionnel. Recommandé pour inviter
          plus tard (Activation). S’il est renseigné, il doit être
          valide : seule cette adresse pourra accepter l’invitation.
          Sans e-mail → fiche club seule.
        </li>
        <li>
          <strong>role</strong> :{" "}
          <code className={styles.code}>player</code>,{" "}
          <code className={styles.code}>coach</code> ou{" "}
          <code className={styles.code}>admin</code> (ou joueur /
          entraîneur / administrateur).
        </li>
        <li>
          Si <strong>team</strong> est rempli,{" "}
          <strong>category</strong> est obligatoire et doit figurer
          dans la liste des catégories du club ci-dessous. Sinon
          laissez team et category vides.
        </li>
        <li>
          Les équipes absentes <strong>du club</strong> sont créées ;
          si le nom existe déjà dans le club, la catégorie est mise à
          jour et les joueurs/coachs sont ajoutés (sans retirer les
          autres). Les admins ne sont pas rattachés automatiquement
          aux équipes.
        </li>
        <li>
          Enregistrez en <strong>.xlsx</strong>, puis choisissez le
          fichier ci-dessous (pas de collage Excel).
        </li>
      </ol>
      <ImportCategoriesBlock sport={sport} allowedCategories={allowedCategories} />
      <pre className={styles.example} aria-label="Exemple Excel">
        {membersCsvTemplate({ categoryExample })}
      </pre>
      <div className={styles.templateActions}>
        <button
          type="button"
          className={styles.templateButtonExcel}
          onClick={onDownloadExcelTemplate}
        >
          Télécharger le modèle Excel
        </button>
      </div>
    </section>
  );
}

/** Onglet Autres formats : consigne d’export CSV puis retour à l’onglet CSV. */
export function OtherImportHelpSection({
  busy,
  onGoToCsvTab,
}: {
  busy: boolean;
  onGoToCsvTab: () => void;
}) {
  return (
    <section
      className={styles.help}
      aria-labelledby="import-help-other-title"
    >
      <h3 id="import-help-other-title" className={styles.helpTitle}>
        Autres formats (Google Sheets, Numbers, LibreOffice…)
      </h3>
      <p className={styles.lead}>
        Ces formats ne sont <strong>pas importés directement</strong>.
        Exportez d’abord en CSV, puis utilisez l’onglet{" "}
        <strong>CSV</strong>.
      </p>
      <ol className={styles.helpSteps}>
        <li>
          Ouvrez votre fichier dans Google Sheets, Numbers,
          LibreOffice Calc, ou un autre tableur.
        </li>
        <li>
          Exportez / téléchargez au format{" "}
          <strong>CSV (UTF-8)</strong> — pas ODS, pas PDF, pas le
          format propriétaire du tableur.
        </li>
        <li>
          Vérifiez que la 1ʳᵉ ligne contient les colonnes :{" "}
          <code className={styles.code}>
            firstName, lastName, role, email, license, team, category
          </code>
          .
        </li>
        <li>
          Passez à l’onglet <strong>CSV</strong> et suivez
          exactement les consignes de cet onglet (catégories, rôles,
          principe fichier prioritaire sur la base).
        </li>
      </ol>
      <div className={dialogStyles.actions}>
        <button
          type="button"
          className={dialogStyles.button}
          onClick={onGoToCsvTab}
          disabled={busy}
        >
          Aller à l’onglet CSV
        </button>
      </div>
    </section>
  );
}
