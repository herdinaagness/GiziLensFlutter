class ScanRequestModel {
  final String? imagePath;
  final String? imageName;
  final String targetProfileName;
  final String notes;
  final String description;

  ScanRequestModel({
    this.imagePath,
    this.imageName,
    this.targetProfileName = 'Saya',
    this.notes = '',
    this.description = '',
  });

  ScanRequestModel copyWith({
    String? imagePath,
    String? imageName,
    String? targetProfileName,
    String? notes,
    String? description,
  }) {
    return ScanRequestModel(
      imagePath: imagePath ?? this.imagePath,
      imageName: imageName ?? this.imageName,
      targetProfileName: targetProfileName ?? this.targetProfileName,
      notes: notes ?? this.notes,
      description: description ?? this.description,
    );
  }
}
