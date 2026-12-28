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
  "Choose Neo Geo Pocket Color BIOS…": "Choisir le BIOS Neo Geo Pocket Color…",
  "Choose your Color BIOS": "Choisissez votre BIOS couleur",
  "Choose your Neo Geo Pocket Color BIOS (65536 bytes). FuturoPlayer keeps a private copy on this computer.":
    "Choisissez votre BIOS Neo Geo Pocket Color (65536 octets). FuturoPlayer en conserve une copie privée sur cet ordinateur.",
  "Color BIOS saved": "BIOS couleur enregistré",
  "It is used the next time you open a Neo Geo Pocket Color game.":
    "Il sera utilisé à la prochaine ouverture d’un jeu Neo Geo Pocket Color.",
  "That file is not a Color BIOS": "Ce fichier n’est pas un BIOS couleur",
  "A Neo Geo Pocket Color BIOS is exactly 65536 bytes.":
    "Un BIOS Neo Geo Pocket Color fait exactement 65536 octets.",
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
  "Choose Neo Geo Pocket Color BIOS…": "Neo-Geo-Pocket-Color-BIOS auswählen …",
  "Choose your Color BIOS": "Color-BIOS auswählen",
  "Choose your Neo Geo Pocket Color BIOS (65536 bytes). FuturoPlayer keeps a private copy on this computer.":
    "Wähle dein Neo-Geo-Pocket-Color-BIOS (65536 Byte). FuturoPlayer behält eine private Kopie auf diesem Computer.",
  "Color BIOS saved": "Color-BIOS gespeichert",
  "It is used the next time you open a Neo Geo Pocket Color game.":
    "Es wird beim nächsten Öffnen eines Neo-Geo-Pocket-Color-Spiels verwendet.",
  "That file is not a Color BIOS": "Diese Datei ist kein Color-BIOS",
  "A Neo Geo Pocket Color BIOS is exactly 65536 bytes.":
    "Ein Neo-Geo-Pocket-Color-BIOS ist genau 65536 Byte groß.",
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
