import 'package:flutter/material.dart';

import 'package:pawtime/models/dog.dart';
import 'package:pawtime/theme/app_colors.dart';

class DogImage extends StatelessWidget {
  final Dog dog;
  final double? width;
  final double? height;
  final double iconSize;

  const DogImage({
    super.key,
    required this.dog,
    this.width,
    this.height,
    this.iconSize = 36,
  });

  @override
  Widget build(BuildContext context) {
    return Image.asset(
      dog.imageAsset,
      width: width,
      height: height,
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => Container(
        width: width,
        height: height,
        color: dog.color,
        child: Center(
          child: Icon(Icons.pets, size: iconSize, color: AppColors.navy),
        ),
      ),
    );
  }
}
