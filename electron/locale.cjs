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

const german = {
  "Save State": "Zustand speichern",
  "Restore State": "Zustand wiederherstellen",
  "Reset": "Zurücksetzen",
  "Pause": "Pause",
  "Resume": "Fortsetzen",
  "Full Screen": "Vollbild",
  "Check for Updates…": "Nach Updates suchen …",
  "Keyboard Shortcuts": "Tastenkürzel",
  "Licence Notices": "Lizenzhinweise",
  "Open Game…": "Spiel öffnen …",
  "Reload Player": "Player neu laden",
  "File": "Datei",
  "Game": "Spiel",
  "View": "Ansicht",
  "Help": "Hilfe",
  "Open Game": "Spiel öffnen",
  "Game files": "Spieldateien",
  "Add Folder": "Ordner hinzufügen",
  "Export save": "Spielstand exportieren",
  "Save files": "Speicherdateien",
  "Check for Updates": "Nach Updates suchen",
  "Open Releases Page": "Versionen ansehen",
  "Close": "Schließen",
  "Bundled browser player": "Integrierter Browser-Player",
  "Updates are manual: download the new version and replace the app. There is no automatic update check.": "Updates erfolgen manuell: Lade die neue Version herunter und ersetze die App. Es gibt keine automatische Update-Suche.",
};

const catalogs = { fr: french, de: german };
let code = "en";
function setLocale(language) {
  const prefix = String(language).split(/[-_]/)[0].toLowerCase();
  code = Object.hasOwn(catalogs, prefix) ? prefix : "en";
  return code;
}
function t(text) {
  const catalog = catalogs[code];
  return catalog && Object.hasOwn(catalog, text) ? catalog[text] : text;
}

module.exports = { setLocale, t, french, german };
