enum PresetCategory {
  general('General'),
  steam('Steam Showcase');

  const PresetCategory(this.label);
  final String label;
}

enum SizeTarget {
  steam5Mb('5 MB', 5 * 1024 * 1024),
  social10Mb('10 MB', 10 * 1024 * 1024),
  none('None', null);

  const SizeTarget(this.label, this.maxBytes);
  final String label;
  final int? maxBytes;
}

/// Output presets covering both general-purpose GIFs and Steam Showcases.
enum SteamPreset {
  compactWeb(
    label: 'Compact web',
    description: 'Lightweight web & chat GIF (480 px)',
    width: 480,
    category: PresetCategory.general,
    supportsSteamPatch: false,
    defaultSizeTarget: SizeTarget.social10Mb,
  ),
  socialHd(
    label: 'Social HD',
    description: 'Crisp social sharing GIF (720 px)',
    width: 720,
    category: PresetCategory.general,
    supportsSteamPatch: false,
    defaultSizeTarget: SizeTarget.social10Mb,
  ),
  custom(
    label: 'Custom width',
    description: 'Free width and target limit',
    width: 506,
    category: PresetCategory.general,
    supportsSteamPatch: false,
    defaultSizeTarget: SizeTarget.none,
  ),
  artworkMain(
    label: 'Artwork main',
    description: 'Center showcase panel (506 px)',
    width: 506,
    category: PresetCategory.steam,
    supportsSteamPatch: true,
    defaultSizeTarget: SizeTarget.steam5Mb,
  ),
  artworkSide(
    label: 'Artwork side',
    description: 'Right showcase strip (100 px)',
    width: 100,
    category: PresetCategory.steam,
    supportsSteamPatch: true,
    defaultSizeTarget: SizeTarget.steam5Mb,
  ),
  featuredArtwork(
    label: 'Featured artwork',
    description: 'Single wide showcase (630 px)',
    width: 630,
    category: PresetCategory.steam,
    supportsSteamPatch: true,
    defaultSizeTarget: SizeTarget.steam5Mb,
  ),
  avatar(
    label: 'Profile avatar',
    description: 'Steam avatar square width (184 px)',
    width: 184,
    category: PresetCategory.steam,
    supportsSteamPatch: false,
    defaultSizeTarget: SizeTarget.steam5Mb,
  );

  const SteamPreset({
    required this.label,
    required this.description,
    required this.width,
    required this.category,
    required this.supportsSteamPatch,
    required this.defaultSizeTarget,
  });

  final String label;
  final String description;
  final int width;
  final PresetCategory category;
  final bool supportsSteamPatch;
  final SizeTarget defaultSizeTarget;

  bool get isSteam => category == PresetCategory.steam;

  /// Current Steam Artwork Showcase upload limit: 5 MB.
  static const int maxSteamBytes = 5 * 1024 * 1024;
}
