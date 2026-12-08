# Comics and sheet music

Two apps read documents on the tablet: **Comics** (`app:Comics`) and **Sheet Music** (`app:SheetMusic`).
Both work offline. Your files stay on the tablet.

## Where the files go

| App | Folder on the tablet | What to copy there |
|---|---|---|
| Comics | `/home/root/rmshell/comics` | `.cbz`, `.cbr`, `.cb7` comic archives and `.pdf` files |
| Sheet Music | `/home/root/rmshell/sheetmusic` | `.pdf`, `.png`, `.jpg` (or `.jpeg`) files |

Copy the files over USB or SSH (for example with `scp`), then open the app and tap **Refresh**.
Names are sorted naturally, so `page2` comes before `page10`. The folder is created when you first open the app.

Comic archives are read with the `rmdoc` helper (`/home/root/rmshell/rmdoc/`, see below). A book is unpacked
into `/tmp/rmdoc-cache` the first time you open it; PDF pages are drawn at the size the screen needs and cached there too.

## Comics

- **Library**: covers of your books, six to a page (‹ Prev / Next ›). A book you have started shows its page
  number; a new book says "New".
- **Reading**: tap the left or right third of the page to turn it. The arrow keys, PageUp/PageDown and a
  Bluetooth page turner also turn pages. The page number is at the bottom and is remembered for each book.
- **Right to left (manga)**: a book whose file name or folder name contains "manga" (or "manhwa", "manhua",
  "japanese") opens right to left: the left side of the page is the next page. Press **Right to left** to change it
  for the book; the choice is remembered.
- **Panels**: press **Panels** to show one panel at a time, filling the screen. The page is analysed for white
  gutters between panels, and panels are read in order (right to left for manga). Tap the right side for the next
  panel; the next tap after the last panel goes to the next page. Panel detection works best on pages with clear
  gutters; a page with no gutters shows whole.
- **Get free comics**: a short list of public-domain comics. Nothing is downloaded until you tap **Download**.
  The files are added to your library.

## Sheet Music

- **Library**: your pieces, six to a page. Tap one to open it.
- **View**: the button at the bottom cycles between **Whole page** (the page fits the screen), **Fit width**
  (the page is as wide as the screen and turns one screen-high piece at a time) and **Two pages** (two facing
  pages side by side; a turn moves on by one page).
- **Page turns**: tap the left or right third, the arrow keys, PageUp/PageDown or a Bluetooth page turner
  or foot pedal. The screen stays on while a piece is open.
- **Set lists**: a set is a list of pieces for one performance. Press **Set lists**, then **New set**, type a name
  and press Enter. Tap pieces to add or remove them, use **Up** and **Down** to change the order, and press
  **Play**: the pieces turn one after another, moving on to the next piece at the end of each.

## The rmdoc helper

`rmdoc/` holds the helper that lists and renders comic archives and PDFs: `rmdoc` (a small shell script),
`bsdtar` (libarchive, BSD licence, reads zip, rar and 7z) and `mutool` (MuPDF, AGPL-3.0, run as a separate
program). `rmdoc/build.sh` builds the two static binaries in the Lima build VM. The launcher package puts them in
`/home/root/rmshell/rmdoc/`. Without them the apps still open, but covers and pages do not show.

## Formats

- Comic archives: CBZ (zip), CBR (rar), CB7 (7z), and plain zip, rar or 7z files with image pages. Pages are
  JPEG, PNG, GIF or WebP images; other files in the archive are ignored.
- PDF: any PDF. Each page is drawn as an image, so scanned PDFs work too.
- Sheet music images: PNG or JPG, one page per file.
