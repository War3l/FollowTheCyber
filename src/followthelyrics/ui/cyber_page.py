import os

from PyQt6.QtCore import Qt
from PyQt6.QtWidgets import QFileDialog
from PyQt6.QtWidgets import QGridLayout
from PyQt6.QtWidgets import QLabel
from PyQt6.QtWidgets import QLineEdit
from PyQt6.QtWidgets import QSlider
from PyQt6.QtWidgets import QWidget

from followthelyrics import i18n
from followthelyrics.system import cyber_mod
from followthelyrics.system import cyber_report
from followthelyrics.ui import widgets

NOT_FOUND = {
    "": (
        "En attente de Cyberpunk",
        "Lance le jeu et mets-le au premier plan une fois, ou choisis son "
        "dossier : l'appli installe le mod toute seule.",
    ),
    "no_cet": (
        "Cyber Engine Tweaks manquant",
        "Installe Cyber Engine Tweaks (Nexus Mods), lance le jeu une fois, "
        "puis reviens ici : l'appli installe le mod toute seule.",
    ),
    "not_game": (
        "Ce n'est pas le dossier de Cyberpunk 2077",
        "Choisis le dossier du jeu, celui qui contient bin, archive et r6.",
    ),
    "no_bundle": (
        "Fichiers du mod introuvables",
        "Retélécharge FollowTheCyber : il manque des fichiers du mod.",
    ),
    "failed": (
        "Installation du mod impossible",
        "Le dossier du jeu est protégé en écriture. Lance l'appli en "
        "administrateur une fois, ou exporte un rapport.",
    ),
}

TOGGLE_ROWS: tuple[tuple[str, str, str | None], ...] = (
    ("enabled", "Paroles dans le jeu", "Coupe tout l'affichage du mod."),
)
EXTRA_ROWS: tuple[tuple[str, str, str | None], ...] = (
    (
        "ground",
        "Paroles au sol",
        "Les paroles peuvent aussi s'écrire par terre, comme sur les murs.",
    ),
    (
        "onads",
        "Sur les pubs et graffitis",
        "Écrit aussi sur les panneaux pub, les néons et par-dessus les "
        "graffitis.",
    ),
    (
        "lookup",
        "Suivre le regard vers le ciel",
        "Quand tu lèves la tête, le texte 3D monte dans le ciel là où tu "
        "regardes.",
    ),
)
FLIP_ROWS: tuple[tuple[str, str, str | None], ...] = (
    ("rotflip", "Inverser l'inclinaison sur les murs", None),
    ("flipy", "Inverser la hauteur", None),
)
CHOICE_ROWS: tuple[tuple[str, str, dict[str, str], str | None], ...] = (
    (
        "show",
        "Afficher",
        {"sky": "Lettres 3D", "walls": "Murs", "both": "Les deux"},
        "Lettres 3D : de vraies lettres en relief posées en arc dans les coins "
        "de ta vue. Murs : les paroles taguées sur les grands murs autour de "
        "toi. Les deux : sur les murs quand il y en a, en lettres 3D sinon.",
    ),
    (
        "style",
        "Style des lettres 3D",
        {"kinetic": "Cinétique", "karaoke": "Karaoké"},
        "Cinétique : les mots apparaissent un par un au fil du chant. "
        "Karaoké : toute la ligne est là en transparent et s'allume mot "
        "par mot.",
    ),
    (
        "color",
        "Couleur des lettres",
        {"sky": "Couleur du ciel", "album": "Album", "white": "Blanc"},
        None,
    ),
    (
        "font",
        "Police",
        {
            "rajdhani": "Rajdhani",
            "orbitron": "Orbitron",
            "custom": "Personnalisée",
        },
        None,
    ),
)
SLIDER_ROWS: tuple[tuple[str, str, int, str, str | None], ...] = (
    ("size", "Taille", 100, "{:.2f}", None),
    (
        "dist",
        "Distance du texte 3D",
        1,
        "{:.0f} m",
        "À quelle distance de toi le texte 3D apparaît. Quand tu bouges, il "
        "se met plus loin tout seul pour te laisser le temps de lire.",
    ),
    ("glow", "Glow", 1000, "{:.2f}", None),
    (
        "track",
        "Espacement des lettres",
        100,
        "{:.2f}",
        "Écarte les lettres du texte 3D, pratique avec Orbitron.",
    ),
    (
        "wallshare",
        "Part sur les murs",
        1,
        "{:.0f} %",
        "En mode « Les deux » : à 100 %, tout va sur les murs quand il y en "
        "a ; à 0 %, tout est en 3D. À 50 %, le mod choisit.",
    ),
    ("pos", "Correction position", 100, "{:.2f}", None),
)
FONT_HINT = (
    "Chemin d'une police du jeu ou d'un mod de police (fichier "
    ".inkfontfamily, visible dans WolvenKit), puis choisis Personnalisée. "
    "Ajoute |Bold à la fin pour un style précis."
)
TESTS = (
    ("test_line", "Tester une ligne"),
    ("test_chorus", "Tester un refrain"),
    ("test_sky", "Message dans le ciel"),
    ("clear_tags", "Effacer les tags"),
)
DEV_ONLY = ("pos",)


def label(text, role):
    w = QLabel(text)
    w.setProperty("role", role)
    w.setWordWrap(True)
    return w


class CyberPage:
    def __init__(self, link, card, button, hbox):
        self.link = link
        self.Card = card
        self.button = button
        self.hbox = hbox
        self.syncing = False
        self.toggles = {}
        self.choices = {}
        self.sliders = {}

    def cards(self):
        cards = [self.build_status(), self.build_now(), self.build_display()]
        if self.link.dev:
            cards.append(self.build_radio())
        cards.append(self.build_tests())
        return cards

    def build_status(self):
        c = self.Card()
        c.add(label(i18n.tr("Liaison avec le mod"), "section"))
        self.link_lbl = label("", "nptitle")
        c.add(self.link_lbl)
        self.link_hint = label("", "hint")
        c.add(self.link_hint)
        self.choose_btn = self.button(i18n.tr("Choisir le dossier du jeu"))
        self.choose_btn.clicked.connect(self.on_choose)
        report = self.button(i18n.tr("Exporter un rapport"))
        report.clicked.connect(self.on_report)
        c.add(self.hbox(self.choose_btn, report))
        self.report_lbl = label("", "hint")
        self.report_lbl.setTextInteractionFlags(
            Qt.TextInteractionFlag.TextSelectableByMouse
        )
        self.report_lbl.hide()
        c.add(self.report_lbl)
        self.facts = {}
        if not self.link.dev:
            return c
        grid = QWidget()
        lay = QGridLayout(grid)
        lay.setContentsMargins(0, 4, 0, 0)
        lay.setHorizontalSpacing(18)
        lay.setVerticalSpacing(6)
        for n, (key, name) in enumerate(
            (
                ("status", "État"),
                ("renderer", "Rendu"),
                ("walls_info", "Murs"),
                ("surfaces", "Surfaces autour"),
                ("aim", "Surface visée"),
                ("speed", "Vitesse"),
                ("tags", "Lettres posées"),
                ("tag_info", "Tags"),
                ("tag_log", "Derniers tags"),
                ("errors", "Erreurs du mod"),
            )
        ):
            name_lbl = label(i18n.tr(name), "hint")
            value = label("—", "rowtitle")
            value.setTextInteractionFlags(
                Qt.TextInteractionFlag.TextSelectableByMouse
            )
            lay.addWidget(name_lbl, n, 0, Qt.AlignmentFlag.AlignTop)
            lay.addWidget(value, n, 1)
            self.facts[key] = value
        lay.setColumnStretch(1, 1)
        c.add(grid)
        return c

    def build_now(self):
        c = self.Card()
        c.add(label(i18n.tr("En ce moment"), "section"))
        self.now_title = label("", "nptitle")
        c.add(self.now_title)
        self.now_source = label("", "hint")
        c.add(self.now_source)
        self.now_line = label("", "rowtitle")
        c.add(self.now_line)
        return c

    def build_display(self):
        c = self.Card(i18n.tr("Dans le jeu"))
        for key, name, hint in TOGGLE_ROWS:
            self.add_toggle(c, key, name, hint)
        for key, name, options, hint in CHOICE_ROWS:
            seg = widgets.Segmented({k: i18n.tr(v) for k, v in options.items()})
            seg.changed.connect(lambda v, k=key: self.on_change(k, v))
            c.add_row(i18n.tr(name), seg, i18n.tr(hint) if hint else None)
            self.choices[key] = seg
        for key, name, hint in EXTRA_ROWS:
            self.add_toggle(c, key, name, hint)
        self.fontpath = QLineEdit()
        self.fontpath.setPlaceholderText("base\\...\\font.inkfontfamily")
        self.fontpath.setFixedWidth(320)
        self.fontpath.editingFinished.connect(
            lambda: self.on_change("fontpath", self.fontpath.text())
        )
        c.add_row(
            i18n.tr("Police personnalisée"), self.fontpath, i18n.tr(FONT_HINT)
        )
        for key, name, mult, fmt, hint in SLIDER_ROWS:
            if key in DEV_ONLY and not self.link.dev:
                continue
            lo, hi = cyber_mod.NUMBERS[key]
            s = QSlider(Qt.Orientation.Horizontal)
            s.setRange(round(lo * mult), round(hi * mult))
            s.setFixedWidth(240)
            value = QLabel()
            value.setProperty("role", "value")
            value.setFixedWidth(52)
            value.setAlignment(
                Qt.AlignmentFlag.AlignRight | Qt.AlignmentFlag.AlignVCenter
            )
            s.valueChanged.connect(
                lambda v, lbl=value, m=mult, f=fmt: lbl.setText(f.format(v / m))
            )
            s.sliderReleased.connect(
                lambda k=key, sl=s, m=mult: self.on_change(k, sl.value() / m)
            )
            s.valueChanged.connect(
                lambda v, k=key, sl=s, m=mult: (
                    None
                    if self.syncing or sl.isSliderDown()
                    else self.on_change(k, v / m)
                )
            )
            c.add_row(
                i18n.tr(name),
                self.hbox(s, value, stretch=False),
                i18n.tr(hint) if hint else None,
            )
            self.sliders[key] = (s, value, mult, fmt)
        if self.link.dev:
            for key, name, hint in FLIP_ROWS:
                self.add_toggle(c, key, name, hint)
        return c

    def build_radio(self):
        c = self.Card(
            i18n.tr("Radio du jeu"),
            i18n.tr(
                "Quand une radio passe dans le jeu et que rien d'autre ne "
                "joue sur ton PC, les paroles du morceau s'affichent. Le "
                "morceau doit commencer pendant que tu écoutes : s'il était "
                "déjà en cours, les paroles attendent le suivant."
            ),
        )
        self.add_toggle(c, "radio", "Paroles de la radio du jeu", None)
        self.radio_lbl = label("", "rowtitle")
        c.add(self.radio_lbl)
        self.radio_hint = label("", "hint")
        c.add(self.radio_hint)
        lo, hi = cyber_mod.RADIO_OFFSET
        self.offset = QSlider(Qt.Orientation.Horizontal)
        self.offset.setRange(round(lo * 4), round(hi * 4))
        self.offset.setFixedWidth(240)
        self.offset_lbl = QLabel()
        self.offset_lbl.setProperty("role", "value")
        self.offset_lbl.setFixedWidth(64)
        self.offset_lbl.setAlignment(
            Qt.AlignmentFlag.AlignRight | Qt.AlignmentFlag.AlignVCenter
        )
        self.offset.valueChanged.connect(self.on_offset)
        c.add_row(
            i18n.tr("Calage de la radio"),
            self.hbox(self.offset, self.offset_lbl, stretch=False),
            i18n.tr("Avance ou retarde les paroles de la radio."),
        )
        restart = self.button(i18n.tr("Le morceau vient de commencer"))
        restart.clicked.connect(lambda: self.link.command("radio_restart"))
        c.add_row(
            i18n.tr("Repartir de zéro"),
            restart,
            i18n.tr(
                "Appuie au tout début d'un morceau pour afficher ses paroles "
                "sans attendre le suivant."
            ),
        )
        return c

    def build_tests(self):
        if not self.link.dev:
            c = self.Card(
                i18n.tr("Vérifier"),
                i18n.tr(
                    "Affiche une ligne d'essai devant toi dans le jeu, sans "
                    "musique."
                ),
            )
            b = self.button(i18n.tr("Vérifier que ça marche"), "main")
            b.clicked.connect(lambda: self.link.command("test_line"))
            c.add(self.hbox(b))
            return c
        c = self.Card(
            i18n.tr("Tests"),
            i18n.tr("Pour voir le rendu tout de suite dans le jeu."),
        )
        row: list = []
        for name, text in TESTS:
            b = self.button(i18n.tr(text), "main" if not row else "ghost")
            b.clicked.connect(lambda _=False, n=name: self.link.command(n))
            row.append(b)
        c.add(self.hbox(*row))
        return c

    def add_toggle(self, card, key, name, hint):
        t = widgets.Toggle()
        t.toggled.connect(lambda on, k=key: self.on_change(k, bool(on)))
        card.add_row(i18n.tr(name), t, i18n.tr(hint) if hint else None)
        self.toggles[key] = t

    def on_change(self, key, value):
        if self.syncing:
            return
        self.link.set(key, value)

    def on_choose(self):
        path = QFileDialog.getExistingDirectory(
            self.choose_btn.window(), i18n.tr("Dossier de Cyberpunk 2077")
        )
        if path:
            self.link.choose(path)

    def on_report(self):
        start = os.path.join(
            os.path.expanduser("~"), "Desktop", cyber_report.default_name()
        )
        path, _ = QFileDialog.getSaveFileName(
            self.choose_btn.window(),
            i18n.tr("Exporter un rapport"),
            start,
            "Zip (*.zip)",
        )
        if not path:
            return
        self.report_lbl.show()
        try:
            cyber_report.write(self.link, path)
        except OSError as e:
            self.report_lbl.setText(i18n.tr("Rapport impossible : ") + str(e))
            return
        self.report_lbl.setText(
            i18n.tr("Rapport enregistré, envoie-le sur Discord : ") + path
        )

    def on_offset(self, v):
        self.offset_lbl.setText(f"{v / 4:+.2f} s")
        if not self.syncing:
            self.link.set_offset(v / 4)

    def sync(self):
        self.syncing = True
        try:
            values = self.link.values
            for key, t in self.toggles.items():
                if t.isChecked() != values[key]:
                    t.setChecked(values[key])
            for key, seg in self.choices.items():
                seg.set_value(values[key])
            fp = getattr(self, "fontpath", None)
            if fp is not None and not fp.hasFocus():
                fp.setText(values.get("fontpath", ""))
            for key, (s, value, mult, fmt) in self.sliders.items():
                if not s.isSliderDown():
                    s.setValue(round(values[key] * mult))
                    value.setText(fmt.format(values[key]))
            if self.link.dev:
                off = self.link.cfg.get("cyber_radio_offset", 0.0)
                self.offset.setValue(round(off * 4))
                self.offset_lbl.setText(f"{off:+.2f} s")
        finally:
            self.syncing = False

    def refresh(self, overlay):
        self.sync()
        link = self.link
        st = link.state or {}
        status = link.install.status if link.install else ""
        self.choose_btn.setVisible(link.bridge.folder is None)
        if link.bridge.folder is None:
            self.link_lbl.setText(
                i18n.tr(NOT_FOUND.get(status, NOT_FOUND[""])[0])
            )
            self.link_hint.setText(
                i18n.tr(NOT_FOUND.get(status, NOT_FOUND[""])[1])
            )
        elif status == "locked":
            self.link_lbl.setText(i18n.tr("Mise à jour du mod en attente"))
            self.link_hint.setText(
                i18n.tr(
                    "Le jeu utilise encore l'ancienne version. Ferme-le : "
                    "l'appli finit la mise à jour toute seule."
                )
            )
        elif link.missing() == "codeware":
            self.link_lbl.setText(i18n.tr("Il manque Codeware"))
            self.link_hint.setText(
                i18n.tr(
                    "Le mod a besoin de RED4ext et de Codeware (sur Nexus "
                    "Mods). Installe-les, puis relance le jeu."
                )
            )
        elif not link.connected():
            self.link_lbl.setText(i18n.tr("Le mod ne répond pas"))
            self.link_hint.setText(
                i18n.tr(
                    "Lance le jeu. S'il est déjà lancé, relance-le, ou "
                    "clique sur « Reload all mods » dans la console CET."
                )
            )
        elif link.outdated():
            self.link_lbl.setText(i18n.tr("Le mod du jeu n'est pas à jour"))
            self.link_hint.setText(
                i18n.tr(
                    "L'appli a installé la nouvelle version : relance le jeu, "
                    "ou clique sur « Reload all mods » dans la console CET."
                )
            )
        elif link.missing() == "archive":
            self.link_lbl.setText(i18n.tr("Relance complètement le jeu"))
            self.link_hint.setText(
                i18n.tr(
                    "Les lettres du mod ne se chargent qu'au démarrage du "
                    "jeu. Ferme Cyberpunk et relance-le : « Reload all mods » "
                    "ne suffit pas."
                )
            )
        elif st.get("rev") != str(link.rev):
            self.link_lbl.setText(i18n.tr("Envoi des réglages…"))
            self.link_hint.setText("")
        else:
            self.link_lbl.setText(i18n.tr("Connecté au mod"))
            self.link_hint.setText(
                i18n.tr("Tout ce que tu changes ici s'applique en direct.")
            )
        live = link.connected()
        if self.facts:
            self.refresh_facts(st, live)
        self.refresh_now(overlay, st, live)
        if link.dev:
            self.refresh_radio(st, live)

    def refresh_facts(self, st, live):
        tags = (
            f"{st.get('tags_live', '0')} ({st.get('tags_queue', '0')} "
            + i18n.tr("en attente")
            + ")"
        )
        speed = st.get("speed", "0") + " km/h"
        if st.get("in_car") == "1":
            speed += " " + i18n.tr("(voiture)")
        surfaces = (
            f"{st.get('surfaces', '0')} · "
            + i18n.tr("petits murs ignorés")
            + f" : {st.get('small_walls', '0')}"
        )
        for key, text in (
            ("status", st.get("status", "")),
            ("renderer", st.get("renderer", "")),
            ("walls_info", st.get("walls_info", "")),
            ("surfaces", surfaces),
            ("aim", st.get("aim", "")),
            ("speed", speed),
            ("tags", tags),
            ("tag_info", st.get("tag_info", "")),
            ("tag_log", st.get("tag_log", "").replace(" ; ", "\n")),
            ("errors", st.get("errors", "").replace(" ; ", "\n")),
        ):
            self.facts[key].setText(text if live and text else "—")

    def refresh_now(self, overlay, st, live):
        t = overlay.track
        if t is None:
            self.now_title.setText(i18n.tr("Aucune musique"))
            self.now_source.setText("")
        else:
            self.now_title.setText(
                t.title + (f" · {t.artist}" if t.artist else "")
            )
            if t.app == cyber_mod.RADIO_APP:
                self.now_source.setText(
                    i18n.tr("Radio du jeu")
                    + (f" · {t.album}" if t.album else "")
                )
            else:
                self.now_source.setText(i18n.tr("Musique de ton PC"))
        line = st.get("line", "") if live else ""
        self.now_line.setText(
            ("« " + line + " »") if line else i18n.tr("Aucune ligne affichée")
        )

    def refresh_radio(self, st, live):
        if not live:
            self.radio_lbl.setText(i18n.tr("Radio : jeu non connecté"))
            self.radio_hint.setText("")
            return
        if not self.link.values["radio"]:
            self.radio_lbl.setText(i18n.tr("Radio : désactivée"))
            self.radio_hint.setText("")
            return
        if st.get("radio_on") != "1":
            self.radio_lbl.setText(
                i18n.tr("Radio : ") + st.get("radio_info", "")
            )
            self.radio_hint.setText("")
            return
        name = st.get("radio_track", "")
        station = st.get("radio_station", "")
        self.radio_lbl.setText(
            f"{station} · {name}" if station else name or "?"
        )
        raw = st.get("radio_raw", "")
        hint = ""
        if st.get("radio_fresh") != "1":
            hint = i18n.tr(
                "Morceau pris en cours : les paroles arrivent au suivant."
            )
        else:
            try:
                secs = int(float(st.get("radio_elapsed", "0")))
            except ValueError:
                secs = 0
            hint = i18n.tr("Depuis {} s").format(secs)
        if self.link.dev and raw and raw != name:
            hint += f"  ·  {raw}"
        self.radio_hint.setText(hint)
