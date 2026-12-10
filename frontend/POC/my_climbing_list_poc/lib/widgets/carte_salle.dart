import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:my_climbing_list_poc/models/plan_salle_model.dart';
import 'package:my_climbing_list_poc/theme/app_theme.dart';

class CarteSalle extends StatefulWidget {
  final PlanSalle plan;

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

  static const double zoomMin = 0.5;
  static const double zoomMax = 10;
  static const double pasZoom = 1.6;

  static const double rayonMinEcran = 6.5;
  static const double rayonToucherEcran = 22;
  static const double facteurActif = 1.2;

  @override
  State<CarteSalle> createState() => _CarteSalleState();
}

class _CarteSalleState extends State<CarteSalle>
    with SingleTickerProviderStateMixin {
  final _controleur = TransformationController();
  late final AnimationController _animation;
  Animation<Matrix4>? _transition;

  final Map<String, TextPainter> _libelles = {};
  String? _police;

  Size _taille = Size.zero;
  bool _contrainteEnCours = false;
  Size? _tailleCadree;
  PlanSalle? _planCadre;

  Rect get _viewBox => widget.plan.viewBox;

  double get _echelleAjustee => _taille.isEmpty
      ? 1
      : min(_taille.width / _viewBox.width, _taille.height / _viewBox.height);

  double get _echelleEcran =>
      _echelleAjustee * _controleur.value.getMaxScaleOnAxis();

  @override
  void initState() {
    super.initState();
    _animation = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 250),
    )..addListener(_suivreAnimation);
    _controleur.addListener(_contraindre);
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

  
  Rect get _dessinAvantZoom {
    final f = _echelleAjustee;
    final decalage = Offset(
      (_taille.width - _viewBox.width * f) / 2,
      (_taille.height - _viewBox.height * f) / 2,
    );
    final cadre = widget.plan.cadrage.shift(-_viewBox.topLeft);
    return Rect.fromLTRB(
            cadre.left * f, cadre.top * f, cadre.right * f, cadre.bottom * f)
        .shift(decalage);
  }

  Matrix4 _matriceCadrage() {
    final dessin = _dessinAvantZoom;
    final k = min(
      _taille.width / dessin.width,
      _taille.height / dessin.height,
    ).clamp(1.0, CarteSalle.zoomMax);
    final centre = dessin.center;
    return Matrix4.identity()
      ..translateByDouble(_taille.width / 2 - k * centre.dx,
          _taille.height / 2 - k * centre.dy, 0, 1)
      ..scaleByDouble(k, k, k, 1);
  }

  void _contraindre() {
    if (_contrainteEnCours || _taille.isEmpty) return;
    final m = _controleur.value;
    final k = m.getMaxScaleOnAxis();
    final t = m.getTranslation();
    final dessin = _dessinAvantZoom;

    double borner(double valeur, double debut, double fin, double taille) {
      final a = -debut * k; // bord de début du dessin collé au bord de l'écran
      final b = taille - fin * k; // bord de fin collé au bord de l'écran
      return valeur.clamp(min(a, b), max(a, b));
    }

    final x = borner(t.x, dessin.left, dessin.right, _taille.width);
    final y = borner(t.y, dessin.top, dessin.bottom, _taille.height);
    if ((x - t.x).abs() < 0.01 && (y - t.y).abs() < 0.01) return;

    _contrainteEnCours = true;
    _controleur.value = m.clone()..setTranslationRaw(x, y, t.z);
    _contrainteEnCours = false;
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

  void _zoomer(double facteur) {
    final actuel = _controleur.value.getMaxScaleOnAxis();
    final cible =
        (actuel * facteur).clamp(CarteSalle.zoomMin, CarteSalle.zoomMax);
    final f = cible / actuel;
    final c = _taille.center(Offset.zero);
    _animerVers(Matrix4.identity()
      ..translateByDouble(c.dx, c.dy, 0, 1)
      ..scaleByDouble(f, f, f, 1)
      ..translateByDouble(-c.dx, -c.dy, 0, 1)
      ..multiply(_controleur.value));
  }

  double _rayonVisuel(ZonePlan z) {
    final r = max(z.rayon, CarteSalle.rayonMinEcran / _echelleEcran);
    return z.id == widget.zoneActive ? r * CarteSalle.facteurActif : r;
  }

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
                // Limites gérées par _contraindre (sur le dessin, pas sur le
                // viewBox entier) : les bornes natives gênent sous le zoom 1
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

  final bool horizontal;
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
