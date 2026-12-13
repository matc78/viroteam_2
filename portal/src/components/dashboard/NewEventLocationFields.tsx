"use client";

import { PlanningSelect } from "./PlanningSelect";
import styles from "./PlanningNewEventDialog.module.css";

/** Champs « Lieu » : dropdown des lieux de pratique et/ou saisie libre (extérieur, Autre). */
export function NewEventLocationFields({
  useLocationDropdown,
  useCustomLocationField,
  useAwayLocationField,
  locationSelectValue,
  locationSelectOptions,
  customLocation,
  saving,
  onLocationSelectChange,
  onCustomLocationChange,
}: {
  useLocationDropdown: boolean;
  useCustomLocationField: boolean;
  useAwayLocationField: boolean;
  locationSelectValue: string;
  locationSelectOptions: Array<{ value: string; label: string }>;
  customLocation: string;
  saving: boolean;
  onLocationSelectChange: (value: string) => void;
  onCustomLocationChange: (value: string) => void;
}) {
  return (
    <>
      {useLocationDropdown ? (
        <div className={styles.field}>
          <label className={styles.label} htmlFor="new-event-location">
            Lieu
          </label>
          <PlanningSelect
            id="new-event-location"
            value={locationSelectValue}
            options={locationSelectOptions}
            onChange={onLocationSelectChange}
            required
            disabled={saving}
            placeholder="Choisir un lieu…"
          />
        </div>
      ) : null}

      {useCustomLocationField ? (
        <div className={styles.field}>
          <label
            className={styles.label}
            htmlFor="new-event-location-custom"
          >
            {useAwayLocationField
              ? "Lieu du match"
              : useLocationDropdown
                ? "Préciser le lieu"
                : "Lieu"}
          </label>
          <input
            id="new-event-location-custom"
            className={styles.input}
            value={customLocation}
            onChange={(changeEvent) =>
              onCustomLocationChange(changeEvent.target.value)
            }
            placeholder={
              useAwayLocationField
                ? "Ville, stade adverse…"
                : "Stade, gymnase…"
            }
            required
            disabled={saving}
          />
        </div>
      ) : null}
    </>
  );
}
