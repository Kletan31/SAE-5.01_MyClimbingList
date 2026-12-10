import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:my_climbing_list_poc/models/plan_salle_model.dart';
import 'package:my_climbing_list_poc/theme/app_theme.dart';

/// Plan 2D interactif d'une salle : fond SVG, zones numérotées cliquables,
/// zoom (pincement ou boutons) et déplacement.
///
/// Le fond et les zones partagent le repère du viewBox SVG : un [FittedBox]
/// adapte ce repère à l'écran, puis [InteractiveViewer] les transforme
/// ensemble. Les zones ne sont donc jamais positionnées en coordonnées écran.
class CarteSalle extends StatefulWidget {
  final PlanSalle plan;

  /// Zones à afficher (discipline courante, zones vides déjà retirées).
  final List<ZonePlan> zones;
  final String? zoneActive;
  final ValueChanged<String> onZoneChoisie;

  const CarteSalle({
    super.key,
    required this.plan,
    required this.zones,
    required this.zoneActive,
    required this.onZoneChoisie,
  });

  // Zoom relatif au plan entier affiché à l'écran (mêmes bornes que la webapp)
  static const double zoomMin = 0.5;
  static const double zoomMax = 10;
  static const double pasZoom = 1.6;

  // Tailles minimales à l'écran (px logiques) pour rester lisible et cliquable
  static const double rayonMinEcran = 6.5;
  static const double rayonToucherEcran = 22;
  static const double facteurActif = 1.2; // r=10 -> r=12 sur la webapp

  @override
  State<CarteSalle> createState() => _CarteSalleState();
}

class _CarteSalleState extends State<CarteSalle>
    with SingleTickerProviderStateMixin {
  final _controleur = TransformationController();
  late final AnimationController _animation;
  Animation<Matrix4>? _transition;

  final Map<String, TextPainter> _libelles = {};
  String? _police; // police du thème, pour les numéros des zones

  Size _taille = Size.zero;
  Size? _tailleCadree;
  PlanSalle? _planCadre;

  Rect get _viewBox => widget.plan.viewBox;

  /// Échelle du FittedBox : viewBox entier -> zone d'affichage.
  double get _echelleAjustee => _taille.isEmpty
      ? 1
      : min(_taille.width / _viewBox.width, _taille.height / _viewBox.height);

  /// Nombre de pixels écran pour une unité du viewBox.
  double get _echelleEcran =>
      _echelleAjustee * _controleur.value.getMaxScaleOnAxis();

  @override
  void initState() {
    super.initState();
    _animation = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 250),
    )..addListener(_suivreAnimation);
  }

  @override
  void dispose() {
    _animation.dispose();
    _controleur.dispose();
    for (final t in _libelles.values) {
      t.dispose();
    }
    super.dispose();
  }

  // ---------- Cadrage et zoom ----------

  /// Matrice qui centre l'emprise utile du plan dans la zone d'affichage.
  Matrix4 _matriceCadrage() {
    final f = _echelleAjustee;
    final decalage = Offset(
      (_taille.width - _viewBox.width * f) / 2,
      (_taille.height - _viewBox.height * f) / 2,
    );
    final cadre = widget.plan.cadrage.shift(-_viewBox.topLeft);
    final k = min(
      _taille.width / (cadre.width * f),
      _taille.height / (cadre.height * f),
    ).clamp(1.0, CarteSalle.zoomMax);
    final centre = cadre.center * f + decalage;
    return Matrix4.identity()
      ..translateByDouble(_taille.width / 2 - k * centre.dx,
          _taille.height / 2 - k * centre.dy, 0, 1)
      ..scaleByDouble(k, k, 1, 1);
  }

  void _cadrerSiNecessaire() {
    if (_planCadre == widget.plan && _tailleCadree == _taille) return;
    _planCadre = widget.plan;
    _tailleCadree = _taille;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !_taille.isEmpty) _controleur.value = _matriceCadrage();
    });
  }

  void _animerVers(Matrix4 cible) {
    _transition = Matrix4Tween(begin: _controleur.value, end: cible).animate(
        CurvedAnimation(parent: _animation, curve: Curves.easeOutCubic));
    _animation.forward(from: 0);
  }

  void _suivreAnimation() {
    final t = _transition;
    if (t != null) _controleur.value = t.value;
  }

  /// Zoom par bouton, centré sur le milieu de la zone d'affichage.
  void _zoomer(double facteur) {
    final actuel = _controleur.value.getMaxScaleOnAxis();
    final cible =
        (actuel * facteur).clamp(CarteSalle.zoomMin, CarteSalle.zoomMax);
    final f = cible / actuel;
    final c = _taille.center(Offset.zero);
    _animerVers(Matrix4.identity()
      ..translateByDouble(c.dx, c.dy, 0, 1)
      ..scaleByDouble(f, f, 1, 1)
      ..translateByDouble(-c.dx, -c.dy, 0, 1)
      ..multiply(_controleur.value));
  }

  // ---------- Sélection ----------

  double _rayonVisuel(ZonePlan z) {
    final r = max(z.rayon, CarteSalle.rayonMinEcran / _echelleEcran);
    return z.id == widget.zoneActive ? r * CarteSalle.facteurActif : r;
  }

  /// Un toucher sélectionne la zone la plus proche (évite les conflits quand
  /// les zones de toucher se chevauchent en vue dézoomée).
  void _toucher(Offset positionPlan) {
    ZonePlan? plusProche;
    var distanceMin = double.infinity;
    for (final z in widget.zones) {
      final d = (z.centre - positionPlan).distance;
      final seuil =
          max(_rayonVisuel(z), CarteSalle.rayonToucherEcran / _echelleEcran);
      if (d <= seuil && d < distanceMin) {
        plusProche = z;
        distanceMin = d;
      }
    }
    if (plusProche != null) widget.onZoneChoisie(plusProche.id);
  }

  TextPainter _libelle(ZonePlan z) => _libelles.putIfAbsent(
        '${z.numero}',
        () => TextPainter(
          text: TextSpan(
            text: '${z.numero}',
            style: TextStyle(
              color: Colors.white,
              fontFamily: _police,
              fontSize: _ZonesPainter.taillePoliceReference,
              fontWeight: FontWeight.bold,
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout(),
      );

  @override
  Widget build(BuildContext context) {
    final police = DefaultTextStyle.of(context).style.fontFamily;
    if (police != _police) {
      _police = police;
      for (final t in _libelles.values) {
        t.dispose();
      }
      _libelles.clear();
    }
    final vb = _viewBox;
    return LayoutBuilder(builder: (context, contraintes) {
      _taille = contraintes.biggest;
      _cadrerSiNecessaire();

      final carte = SizedBox(
        width: vb.width,
        height: vb.height,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapUp: (d) => _toucher(d.localPosition + vb.topLeft),
          child: Stack(children: [
            // Le fond ne dépend pas de la sélection : isolé pour ne pas être
            // redessiné à chaque clic ou zoom
            Positioned.fill(
              child: RepaintBoundary(
                child: SvgPicture.string(
                  widget.plan.svgFond,
                  width: vb.width,
                  height: vb.height,
                  fit: BoxFit.fill,
                  excludeFromSemantics: true,
                ),
              ),
            ),
            Positioned.fill(
              child: CustomPaint(
                painter: _ZonesPainter(
                  zones: widget.zones,
                  zoneActive: widget.zoneActive,
                  origine: vb.topLeft,
                  rayonVisuel: _rayonVisuel,
                  libelle: _libelle,
                  repaint: _controleur,
                ),
              ),
            ),
            // Cibles d'accessibilité (lecteur d'écran, tests) : la détection
            // du toucher se fait au niveau du GestureDetector parent
            for (final z in widget.zones)
              Positioned(
                left: z.centre.dx - vb.left - z.rayon,
                top: z.centre.dy - vb.top - z.rayon,
                width: z.rayon * 2,
                height: z.rayon * 2,
                child: Semantics(
                  key: ValueKey('zone-${z.id}'),
                  button: true,
                  selected: z.id == widget.zoneActive,
                  label: z.libelle,
                  onTap: () => widget.onZoneChoisie(z.id),
                  child: const SizedBox.expand(),
                ),
              ),
          ]),
        ),
      );

      return ClipRect(
        child: ColoredBox(
          color: AppTheme.planFond,
          child: Stack(children: [
            Positioned.fill(
              child: InteractiveViewer(
                transformationController: _controleur,
                minScale: CarteSalle.zoomMin,
                maxScale: CarteSalle.zoomMax,
                boundaryMargin: const EdgeInsets.all(double.infinity),
                onInteractionStart: (_) => _animation.stop(),
                child: FittedBox(child: carte),
              ),
            ),
            Positioned(
              right: 8,
              bottom: 8,
              child: _BoutonsZoom(
                horizontal: _taille.height < _BoutonsZoom.hauteurVerticale + 16,
                onPlus: () => _zoomer(CarteSalle.pasZoom),
                onMoins: () => _zoomer(1 / CarteSalle.pasZoom),
                onRecentrer: () => _animerVers(_matriceCadrage()),
              ),
            ),
          ]),
        ),
      );
    });
  }
}

class _ZonesPainter extends CustomPainter {
  static const double taillePoliceReference = 20;

  final List<ZonePlan> zones;
  final String? zoneActive;
  final Offset origine;
  final double Function(ZonePlan) rayonVisuel;
  final TextPainter Function(ZonePlan) libelle;

  _ZonesPainter({
    required this.zones,
    required this.zoneActive,
    required this.origine,
    required this.rayonVisuel,
    required this.libelle,
    required Listenable repaint, // redessine à chaque zoom sans rebuild
  }) : super(repaint: repaint);

  @override
  void paint(Canvas canvas, Size size) {
    canvas.translate(-origine.dx, -origine.dy);
    final normal = Paint()..color = AppTheme.planZone;
    final actif = Paint()..color = AppTheme.planZoneActive;
    final contour = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke;

    ZonePlan? active;
    for (final z in zones) {
      if (z.id == zoneActive) {
        active = z; // dessinée en dernier, au-dessus des autres
      } else {
        _dessinerZone(canvas, z, normal, contour);
      }
    }
    if (active != null) _dessinerZone(canvas, active, actif, contour);
  }

  void _dessinerZone(Canvas canvas, ZonePlan z, Paint fond, Paint contour) {
    final r = rayonVisuel(z);
    canvas.drawCircle(z.centre, r, fond);
    canvas.drawCircle(z.centre, r, contour..strokeWidth = r * 0.12);

    // Le libellé est mis en page une seule fois puis mis à l'échelle
    final texte = libelle(z);
    final largeurMax = r * 1.6;
    final echelle =
        min(r * 1.1, largeurMax * taillePoliceReference / texte.width) /
            taillePoliceReference;
    canvas
      ..save()
      ..translate(z.centre.dx, z.centre.dy)
      ..scale(echelle);
    texte.paint(canvas, Offset(-texte.width / 2, -texte.height / 2));
    canvas.restore();
  }

  @override
  bool shouldRepaint(_ZonesPainter old) =>
      old.zones != zones ||
      old.zoneActive != zoneActive ||
      old.origine != origine;
}

class _BoutonsZoom extends StatelessWidget {
  static const double hauteurVerticale = 3 * 40;

  final bool horizontal; // en ligne quand la carte est peu haute
  final VoidCallback onPlus, onMoins, onRecentrer;

  const _BoutonsZoom({
    required this.horizontal,
    required this.onPlus,
    required this.onMoins,
    required this.onRecentrer,
  });

  @override
  Widget build(BuildContext context) => Material(
        color: Colors.white,
        elevation: 2,
        borderRadius: BorderRadius.circular(8),
        child: Flex(
            direction: horizontal ? Axis.horizontal : Axis.vertical,
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                visualDensity: VisualDensity.compact,
                iconSize: 20,
                tooltip: 'Zoomer',
                icon: const Icon(Icons.add, color: Colors.black87),
                onPressed: onPlus,
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                iconSize: 20,
                tooltip: 'Dézoomer',
                icon: const Icon(Icons.remove, color: Colors.black87),
                onPressed: onMoins,
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                iconSize: 20,
                tooltip: 'Recentrer le plan',
                icon: const Icon(Icons.center_focus_strong,
                    color: Colors.black87),
                onPressed: onRecentrer,
              ),
            ]),
      );
}
