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
  "Updates are manual: download the new version and replace the app. There is no automatic update check.": "Updates erfolgen manuell: Lade die neue Version herunter und ersetze die App. Es gibt keine automatische Update-Suche.",
};

const italian = {
  "Save State": "Salva stato",
  "Restore State": "Ripristina stato",
  "Reset": "Reset",
  "Pause": "Pausa",
  "Resume": "Riprendi",
  "Full Screen": "Schermo intero",
  "Check for Updates…": "Cerca aggiornamenti…",
  "Keyboard Shortcuts": "Scorciatoie da tastiera",
  "Licence Notices": "Note sulle licenze",
  "Open Game…": "Apri gioco…",
  "Choose Neo Geo Pocket Color BIOS…": "Scegli BIOS Neo Geo Pocket Color…",
  "Choose your Color BIOS": "Scegli il tuo BIOS Color",
  "Choose your Neo Geo Pocket Color BIOS (65536 bytes). FuturoPlayer keeps a private copy on this computer.": "Scegli il tuo BIOS Neo Geo Pocket Color (65536 byte). FuturoPlayer ne conserva una copia privata su questo computer.",
  "Color BIOS saved": "BIOS Color salvato",
  "It is used the next time you open a Neo Geo Pocket Color game.": "Verrà usato la prossima volta che apri un gioco Neo Geo Pocket Color.",
  "That file is not a Color BIOS": "Quel file non è un BIOS Color",
  "A Neo Geo Pocket Color BIOS is exactly 65536 bytes.": "Un BIOS Neo Geo Pocket Color è di esattamente 65536 byte.",
  "Reload Player": "Ricarica lettore",
  "File": "File",
  "Game": "Gioco",
  "View": "Vista",
  "Help": "Aiuto",
  "Open Game": "Apri gioco",
  "Game files": "File di gioco",
  "Add Folder": "Aggiungi cartella",
  "Export save": "Esporta salvataggio",
  "Save files": "File di salvataggio",
  "Check for Updates": "Cerca aggiornamenti",
  "Open Releases Page": "Apri pagina delle versioni",
  "Close": "Chiudi",
  "Updates are manual: download the new version and replace the app. There is no automatic update check.": "Gli aggiornamenti sono manuali: scarica la nuova versione e sostituisci l’app. Non c’è un controllo automatico degli aggiornamenti.",
};

const spanish = {
  "Save State": "Guardar estado",
  "Restore State": "Restaurar estado",
  "Reset": "Reiniciar",
  "Pause": "Pausa",
  "Resume": "Continuar",
  "Full Screen": "Pantalla completa",
  "Check for Updates…": "Buscar actualizaciones…",
  "Keyboard Shortcuts": "Atajos de teclado",
  "Licence Notices": "Avisos de licencia",
  "Open Game…": "Abrir juego…",
  "Choose Neo Geo Pocket Color BIOS…": "Elegir BIOS de Neo Geo Pocket Color…",
  "Choose your Color BIOS": "Elige tu BIOS Color",
  "Choose your Neo Geo Pocket Color BIOS (65536 bytes). FuturoPlayer keeps a private copy on this computer.": "Elige tu BIOS de Neo Geo Pocket Color (65536 bytes). FuturoPlayer guarda una copia privada en este ordenador.",
  "Color BIOS saved": "BIOS Color guardada",
  "It is used the next time you open a Neo Geo Pocket Color game.": "Se usará la próxima vez que abras un juego de Neo Geo Pocket Color.",
  "That file is not a Color BIOS": "Ese archivo no es una BIOS Color",
  "A Neo Geo Pocket Color BIOS is exactly 65536 bytes.": "Una BIOS de Neo Geo Pocket Color ocupa exactamente 65536 bytes.",
  "Reload Player": "Recargar reproductor",
  "File": "Archivo",
  "Game": "Juego",
  "View": "Ver",
  "Help": "Ayuda",
  "Open Game": "Abrir juego",
  "Game files": "Archivos de juego",
  "Add Folder": "Añadir carpeta",
  "Export save": "Exportar partida",
  "Save files": "Archivos de guardado",
  "Check for Updates": "Buscar actualizaciones",
  "Open Releases Page": "Abrir página de versiones",
  "Close": "Cerrar",
  "Updates are manual: download the new version and replace the app. There is no automatic update check.": "Las actualizaciones son manuales: descarga la nueva versión y sustituye la aplicación. No hay comprobación automática.",
};

const catalogs = { fr: french, de: german, it: italian, es: spanish };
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

module.exports = { setLocale, t, french, german, italian, spanish };
