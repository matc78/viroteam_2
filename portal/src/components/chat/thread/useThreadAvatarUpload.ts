"use client";

import { useRef, type ChangeEvent } from "react";
import { useAuth } from "@/lib/firebase/AuthProvider";
import { uploadAndSetConversationAvatar } from "@/lib/firebase/chatService";
import { chatCopy } from "@/lib/copy/chatCopy";

type UseThreadAvatarUploadParams = {
  clubId: string;
  conversationId: string;
  /** Ferme le menu de l'en-tête (ouverture du sélecteur de fichier). */
  onCloseMenu: () => void;
  onError: (message: string) => void;
};

/** Changement d'avatar de groupe : sélecteur de fichier + upload. */
export function useThreadAvatarUpload({
  clubId,
  conversationId,
  onCloseMenu,
  onError,
}: UseThreadAvatarUploadParams) {
  const { user } = useAuth();
  const avatarMenuInputRef = useRef<HTMLInputElement | null>(null);

  async function handleChangeAvatar(file: File) {
    if (!user) return;
    const bytes = await file.arrayBuffer();
    const contentType = file.type.startsWith("image/")
      ? file.type
      : "image/jpeg";
    await uploadAndSetConversationAvatar({
      clubId,
      conversationId,
      uid: user.uid,
      bytes,
      contentType,
    });
  }

  function openChangeAvatarFromMenu() {
    onCloseMenu();
    avatarMenuInputRef.current?.click();
  }

  async function handleAvatarMenuFileChange(
    event: ChangeEvent<HTMLInputElement>,
  ) {
    const file = event.target.files?.[0] ?? null;
    if (!file) return;
    try {
      await handleChangeAvatar(file);
    } catch {
      onError(chatCopy.groupAvatarUploadFailed);
    } finally {
      if (avatarMenuInputRef.current) avatarMenuInputRef.current.value = "";
    }
  }

  return {
    avatarMenuInputRef,
    openChangeAvatarFromMenu,
    handleChangeAvatar,
    handleAvatarMenuFileChange,
  };
}
