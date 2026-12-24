import 'dart:math' as math;

/// Configuration for the nature-inspired daily-growth tree algorithm.
///
/// These parameters act as the tree's "DNA" — they control how it responds
/// to each day of growth. Different parameter sets produce different species
/// forms (excurrent/conical vs. decurrent/spreading).
class NaturalTreeParameters {
  // ── Primary growth (extension) ──────────────────────────────────────

  /// Base extension per day at full vigor, in canvas units.
  final double dailyGrowthRate;

  /// How strongly the apical (leading) bud suppresses lateral buds. 0 = no
  /// suppression (bushy), 1 = complete suppression (single pole).
  final double apicalDominance;

  /// Fraction of daily growth that random variation can add or subtract.
  final double growthVariation;

  // ── Branching ───────────────────────────────────────────────────────

  /// Approximate days of growth between lateral-bud formation points.
  /// Lower = denser branching.
  final int branchingInterval;

  /// Base angle (radians) that lateral branches deviate from the parent.
  final double baseBranchAngle;

  /// Random jitter added to lateral branch angles.
  final double branchAngleVariation;

  /// Probability (0-1) that a lateral bud actually breaks and grows.
  /// Buds further from the apex have higher effective probability.
  final double budBreakProbability;

  // ── Tropisms (directional growth responses) ─────────────────────────

  /// Strength of the pull toward "up" (-π/2). Higher = more upright.
  final double gravitropicStrength;

  /// Strength of the pull outward / toward light. Gives crown spread.
  final double phototropicStrength;

  /// How strongly lateral branches prefer horizontal growth (0 = vertical,
  /// 1 = fully horizontal). Increases with depth.
  final double plagiotropicStrength;

  // ── Secondary growth (thickening) ───────────────────────────────────

  /// Base thickness added per day per unit of supported leaf mass.
  final double thicknessGrowthRate;

  /// Exponent for the pipe-model relationship: cross-sectional area ∝
  /// (supported leaf mass) ^ (1/pipeModelExponent). Typical values 2.0–3.0.
  final double pipeModelExponent;

  /// How fast thickness converges toward the pipe-model target per day
  /// (fraction of the gap closed each step). Range 0.02–0.30.
  final double thickeningSpeed;

  // ── Senescence / self-pruning ───────────────────────────────────────

  /// Vigor below this threshold stops growth.
  final double selfPruningVigorThreshold;

  /// Consecutive days a branch must stay below the vigor threshold before
  /// it is pruned.
  final int selfPruningAgeThreshold;

  // ── Lifecycle ───────────────────────────────────────────────────────

  /// Age (days) at which the growth rate multiplier reaches 0.5 (sigmoid
  /// midpoint). Beyond this, the tree grows more slowly.
  final int maturityAge;

  /// Age (days) after which the trunk's apical bud may divide into
  /// co-dominant leaders, creating a decurrent crown. Set to a very high
  /// value (999) for excurrent trees (pine, cypress).
  final int trunkDivideAge;

  /// Seed for reproducible randomness.
  final int seed;

  const NaturalTreeParameters({
    this.dailyGrowthRate = 1.8,
    this.apicalDominance = 0.78,
    this.growthVariation = 0.25,
    this.branchingInterval = 6,
    this.baseBranchAngle = 38.0 * math.pi / 180,
    this.branchAngleVariation = 0.35,
    this.budBreakProbability = 0.65,
    this.gravitropicStrength = 0.22,
    this.phototropicStrength = 0.10,
    this.plagiotropicStrength = 0.45,
    this.thicknessGrowthRate = 0.018,
    this.pipeModelExponent = 2.2,
    this.thickeningSpeed = 0.10,
    this.selfPruningVigorThreshold = 0.06,
    this.selfPruningAgeThreshold = 14,
    this.maturityAge = 300,
    this.trunkDivideAge = 120,
    this.seed = 42,
  });

  NaturalTreeParameters copyWith({
    double? dailyGrowthRate,
    double? apicalDominance,
    double? growthVariation,
    int? branchingInterval,
    double? baseBranchAngle,
    double? branchAngleVariation,
    double? budBreakProbability,
    double? gravitropicStrength,
    double? phototropicStrength,
    double? plagiotropicStrength,
    double? thicknessGrowthRate,
    double? pipeModelExponent,
    double? thickeningSpeed,
    double? selfPruningVigorThreshold,
    int? selfPruningAgeThreshold,
    int? maturityAge,
    int? trunkDivideAge,
    int? seed,
  }) {
    return NaturalTreeParameters(
      dailyGrowthRate: dailyGrowthRate ?? this.dailyGrowthRate,
      apicalDominance: apicalDominance ?? this.apicalDominance,
      growthVariation: growthVariation ?? this.growthVariation,
      branchingInterval: branchingInterval ?? this.branchingInterval,
      baseBranchAngle: baseBranchAngle ?? this.baseBranchAngle,
      branchAngleVariation: branchAngleVariation ?? this.branchAngleVariation,
      budBreakProbability: budBreakProbability ?? this.budBreakProbability,
      gravitropicStrength: gravitropicStrength ?? this.gravitropicStrength,
      phototropicStrength: phototropicStrength ?? this.phototropicStrength,
      plagiotropicStrength: plagiotropicStrength ?? this.plagiotropicStrength,
      thicknessGrowthRate: thicknessGrowthRate ?? this.thicknessGrowthRate,
      pipeModelExponent: pipeModelExponent ?? this.pipeModelExponent,
      thickeningSpeed: thickeningSpeed ?? this.thickeningSpeed,
      selfPruningVigorThreshold:
          selfPruningVigorThreshold ?? this.selfPruningVigorThreshold,
      selfPruningAgeThreshold:
          selfPruningAgeThreshold ?? this.selfPruningAgeThreshold,
      maturityAge: maturityAge ?? this.maturityAge,
      trunkDivideAge: trunkDivideAge ?? this.trunkDivideAge,
      seed: seed ?? this.seed,
    );
  }

  /// Creates a parameter set tuned for a spreading / decurrent form
  /// (like an oak or maple).
  factory NaturalTreeParameters.spreading({int seed = 42}) {
    return NaturalTreeParameters(
      dailyGrowthRate: 1.5,
      apicalDominance: 0.45,
      growthVariation: 0.30,
      branchingInterval: 4,
      baseBranchAngle: 50.0 * math.pi / 180,
      branchAngleVariation: 0.40,
      budBreakProbability: 0.75,
      gravitropicStrength: 0.12,
      phototropicStrength: 0.15,
      plagiotropicStrength: 0.65,
      thicknessGrowthRate: 0.12,
      pipeModelExponent: 2.0,
      thickeningSpeed: 0.10,
      selfPruningVigorThreshold: 0.04,
      selfPruningAgeThreshold: 18,
      maturityAge: 250,
      trunkDivideAge: 100,
      seed: seed,
    );
  }

  /// Creates a parameter set tuned for an excurrent / conical form
  /// (like a pine or cypress).
  factory NaturalTreeParameters.conical({int seed = 42}) {
    return NaturalTreeParameters(
      dailyGrowthRate: 2.0,
      apicalDominance: 0.90,
      growthVariation: 0.15,
      branchingInterval: 8,
      baseBranchAngle: 25.0 * math.pi / 180,
      branchAngleVariation: 0.20,
      budBreakProbability: 0.55,
      gravitropicStrength: 0.30,
      phototropicStrength: 0.04,
      plagiotropicStrength: 0.30,
      thicknessGrowthRate: 0.08,
      pipeModelExponent: 2.8,
      thickeningSpeed: 0.06,
      selfPruningVigorThreshold: 0.08,
      selfPruningAgeThreshold: 10,
      maturityAge: 400,
      trunkDivideAge: 999,
      seed: seed,
    );
  }

  Map<String, dynamic> toJson() => {
        'dailyGrowthRate': dailyGrowthRate,
        'apicalDominance': apicalDominance,
        'growthVariation': growthVariation,
        'branchingInterval': branchingInterval,
        'baseBranchAngle': baseBranchAngle,
        'branchAngleVariation': branchAngleVariation,
        'budBreakProbability': budBreakProbability,
        'gravitropicStrength': gravitropicStrength,
        'phototropicStrength': phototropicStrength,
        'plagiotropicStrength': plagiotropicStrength,
        'thicknessGrowthRate': thicknessGrowthRate,
        'pipeModelExponent': pipeModelExponent,
        'thickeningSpeed': thickeningSpeed,
        'selfPruningVigorThreshold': selfPruningVigorThreshold,
        'selfPruningAgeThreshold': selfPruningAgeThreshold,
        'maturityAge': maturityAge,
        'trunkDivideAge': trunkDivideAge,
        'seed': seed,
      };

  factory NaturalTreeParameters.fromJson(Map<String, dynamic> json) {
    return NaturalTreeParameters(
      dailyGrowthRate: (json['dailyGrowthRate'] as num).toDouble(),
      apicalDominance: (json['apicalDominance'] as num).toDouble(),
      growthVariation: (json['growthVariation'] as num).toDouble(),
      branchingInterval: json['branchingInterval'] as int,
      baseBranchAngle: (json['baseBranchAngle'] as num).toDouble(),
      branchAngleVariation: (json['branchAngleVariation'] as num).toDouble(),
      budBreakProbability: (json['budBreakProbability'] as num).toDouble(),
      gravitropicStrength: (json['gravitropicStrength'] as num).toDouble(),
      phototropicStrength: (json['phototropicStrength'] as num).toDouble(),
      plagiotropicStrength: (json['plagiotropicStrength'] as num).toDouble(),
      thicknessGrowthRate: (json['thicknessGrowthRate'] as num).toDouble(),
      pipeModelExponent: (json['pipeModelExponent'] as num).toDouble(),
      thickeningSpeed: (json['thickeningSpeed'] as num?)?.toDouble() ?? 0.10,
      selfPruningVigorThreshold:
          (json['selfPruningVigorThreshold'] as num).toDouble(),
      selfPruningAgeThreshold: json['selfPruningAgeThreshold'] as int,
      maturityAge: json['maturityAge'] as int,
      trunkDivideAge: json['trunkDivideAge'] as int? ?? 120,
      seed: json['seed'] as int,
    );
  }
}
