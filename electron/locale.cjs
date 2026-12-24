// SPDX-License-Identifier: Apache-2.0
"use strict";

const french = {
  "Save State": "Sauvegarder l’état",
  "Restore State": "Restaurer l’état",
  Reset: "Réinitialiser",
  Pause: "Pause",
  Resume: "Reprendre",
  "Full Screen": "Plein écran",
  "Check for Updates…": "Rechercher des mises à jour…",
  "Keyboard Shortcuts": "Raccourcis clavier",
  "Licence Notices": "Licences",
  "Open Game…": "Ouvrir un jeu…",
  "Reload Player": "Recharger le lecteur",
  File: "Fichier",
  Game: "Jeu",
  View: "Présentation",
  Help: "Aide",
  "Open Game": "Ouvrir un jeu",
  "Game files": "Fichiers de jeu",
  "Add Folder": "Ajouter un dossier",
  "Export save": "Exporter la sauvegarde",
  "Save files": "Fichiers de sauvegarde",
  "Check for Updates": "Rechercher des mises à jour",
  "Open Releases Page": "Voir les versions",
  Close: "Fermer",
  "Bundled browser player": "Lecteur web intégré",
  "Updates are manual: download the new version and replace the app. There is no automatic update check.":
    "Pour mettre à jour FuturoPlayer, téléchargez la nouvelle version et remplacez l’application. La recherche de mises à jour est manuelle.",
};

let useFrench = false;
function setLocale(language) {
  useFrench = /^fr(?:[-_]|$)/i.test(language);
  return useFrench ? "fr" : "en";
}
function t(text) {
  return useFrench && Object.hasOwn(french, text) ? french[text] : text;
}

module.exports = { setLocale, t };
