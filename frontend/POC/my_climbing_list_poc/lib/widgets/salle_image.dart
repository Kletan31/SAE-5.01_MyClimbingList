import 'package:flutter/material.dart';

class SalleImage extends StatelessWidget {
  const SalleImage({
    super.key,
    required this.url,
    this.width = 140,
    this.borderRadius = 8,
  });

  final String? url;
  final double width;
  final double borderRadius;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        // Le Stack est nécessaire : la liste des salles mesure la hauteur de ses
        // cartes avec IntrinsicHeight, que le LayoutBuilder de l'image refuse.
        child: Stack(children: [Positioned.fill(child: _image(context))]),
      ),
    );
  }

  Widget _image(BuildContext context) {
    final adresse = url;
    if (adresse == null) return const _Placeholder();

    final pixelRatio = MediaQuery.devicePixelRatioOf(context);

    return LayoutBuilder(
      builder: (context, constraints) => Image.network(
        adresse,
        fit: BoxFit.cover,
        cacheHeight: (constraints.maxHeight * pixelRatio).round(),
        loadingBuilder: (_, image, progression) => progression == null
            ? image
            : Container(color: Colors.grey.shade300),
        errorBuilder: (_, error, __) {
          debugPrint(
              'SalleImage : échec du chargement de "$adresse" -> $error');
          return const _Placeholder();
        },
      ),
    );
  }
}

/// TODO :
/// utiliser cached_network_image pour mettre en cache les images même à la
/// fermeture de l'application

class _Placeholder extends StatelessWidget {
  const _Placeholder();

  @override
  Widget build(BuildContext context) {
    return Container(
      color: Colors.grey.shade300,
      child: const Icon(Icons.image_not_supported),
    );
  }
}
