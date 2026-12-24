import 'dart:math' as math;
import 'dart:ui';
import 'package:silva/models/tree/natural_parameters.dart';
import 'package:silva/models/tree/natural_tree_state.dart';


/// Nature-inspired daily-growth tree simulator.
///
/// Unlike [TreeGenerator] which produces the entire tree skeleton in one
/// pass from a growth percentage, this generator models individual days.
/// Each call to [growOneDay] extends branch tips, may form lateral buds,
/// thickens existing wood via the pipe model, and prunes unproductive
/// branches — approximating how a real tree grows.
///
/// Usage:
/// ```dart
/// var tree = NaturalTreeGenerator.initialize(treeSize: 300);
/// for (int i = 0; i < 365; i++) {
///   tree = NaturalTreeGenerator.growOneDay(tree, params);
/// }
/// ```
class NaturalTreeGenerator {
  NaturalTreeGenerator._();

  // ── Initialization ──────────────────────────────────────────────────

  /// Creates a seedling: a short vertical trunk with a single active tip.
  static NaturalTreeState initialize({
    required double treeSize,
    NaturalTreeParameters params = const NaturalTreeParameters(),
    int initialAge = 0,
  }) {
    final baseX = treeSize * 0.5;
    final baseY = treeSize * 0.82;
    final seedlingLength = treeSize * 0.03;
    final angle = -math.pi / 2; // straight up

    final trunk = NaturalBranchState(
      id: '0',
      attachIndex: 0,
      points: [
        Offset(baseX, baseY),
        Offset(baseX, baseY + math.sin(angle) * seedlingLength),
      ],
      thicknesses: [treeSize * 0.008, treeSize * 0.003],
      angle: angle,
      vigor: 0.35, // starts modest — increases as it establishes
      depth: 0,
      age: 0,
    );

    return NaturalTreeState(
      age: initialAge,
      treeSize: treeSize,
      trunk: trunk,
    );
  }

  // ── Daily growth ────────────────────────────────────────────────────

  /// Advances the tree by one day: extends tips, forms branches, thickens,
  /// prunes. Returns a new immutable state.
  static NaturalTreeState growOneDay(
    NaturalTreeState tree,
    NaturalTreeParameters params,
  ) {
    final random = math.Random(params.seed + tree.age);
    final newAge = tree.age + 1;

    // 1. Extend all alive branches and form lateral buds
    final grownTrunk = _growBranch(
      tree.trunk,
      params,
      newAge,
      random,
    );

    // 2. Apply secondary thickening (bottom-up pipe model)
    final thickenedTrunk = _applyThickening(grownTrunk, params);

    // 3. Prune dead branches
    final prunedTrunk = _pruneDeadBranches(thickenedTrunk, params);

    return NaturalTreeState(
      age: newAge,
      treeSize: tree.treeSize,
      trunk: prunedTrunk,
    );
  }

  /// Advances the tree by [days] days. More efficient than calling
  /// [growOneDay] in a loop when you don't need intermediate states.
  static NaturalTreeState growMultipleDays(
    NaturalTreeState tree,
    NaturalTreeParameters params,
    int days,
  ) {
    var current = tree;
    for (int i = 0; i < days; i++) {
      current = growOneDay(current, params);
    }
    return current;
  }

  // ── Internal: primary growth ────────────────────────────────────────

  /// Recursively extends a branch and all its living children.
  static NaturalBranchState _growBranch(
    NaturalBranchState branch,
    NaturalTreeParameters params,
    int treeAge,
    math.Random parentRandom,
  ) {
    if (!branch.isAlive) return branch;

    // Use a deterministic sub-random for this branch so results are
    // reproducible regardless of traversal order.
    final branchRandom = math.Random(
      params.seed + treeAge + _stableHash(branch.id),
    );

    // ── Extend the tip ────────────────────────────────────────────
    final ageFactor = _sigmoidAgeMultiplier(treeAge, params.maturityAge);
    final vigorFactor = branch.vigor.clamp(0.0, 1.0);
    final variation =
        1.0 + (branchRandom.nextDouble() - 0.5) * params.growthVariation * 2.0;
    final growthAmount =
        params.dailyGrowthRate * vigorFactor * ageFactor * variation;

    // Tropism: adjust growth direction
    final newAngle = _applyTropisms(
      currentAngle: branch.angle,
      depth: branch.depth,
      parentAngle: branch.angle,
      params: params,
      random: branchRandom,
    );

    final newTip = Offset(
      branch.tip.dx + math.cos(newAngle) * growthAmount,
      branch.tip.dy + math.sin(newAngle) * growthAmount,
    );

    final newPoints = [...branch.points, newTip];
    final newThicknesses = [
      ...branch.thicknesses,
      params.thicknessGrowthRate * 0.3, // initial thin tip
    ];

    // Vigor evolves: young branches gain vigor, old ones slowly lose it
    double newVigor;
    if (branch.age < 15) {
      newVigor = (branch.vigor + 0.03).clamp(0.0, 1.0);
    } else if (branch.age > 200) {
      newVigor = (branch.vigor - 0.001).clamp(0.0, 1.0);
    } else {
      newVigor = branch.vigor;
    }

    // Check self-pruning threshold
    int newLowVigorDays = branch.lowVigorDays;
    if (newVigor < params.selfPruningVigorThreshold) {
      newLowVigorDays++;
    } else {
      newLowVigorDays = 0;
    }

    final pruned =
        newLowVigorDays >= params.selfPruningAgeThreshold &&
        branch.totalDescendantLeafCount == 0;

    // ── Grow children ─────────────────────────────────────────────
    final grownChildren = branch.children
        .map((c) => _growBranch(c, params, treeAge, parentRandom))
        .toList();

    // ── Maybe form new lateral branches ────────────────────────────
    final newChildren = <NaturalBranchState>[...grownChildren];

    // Form lateral buds every branchingInterval days of branch growth
    if (branch.age > 3 &&
        (branch.age - 3) % params.branchingInterval == 0 &&
        branch.age < 200) {
      final lateralBranches = _tryFormLateralBranches(
        branch: branch.copyWith(
          points: newPoints,
          thicknesses: newThicknesses,
          angle: newAngle,
          vigor: newVigor,
          age: branch.age + 1,
        ),
        params: params,
        random: branchRandom,
        treeAge: treeAge,
      );
      newChildren.addAll(lateralBranches);
    }

    return branch.copyWith(
      points: newPoints,
      thicknesses: newThicknesses,
      angle: newAngle,
      vigor: newVigor,
      lowVigorDays: newLowVigorDays,
      age: branch.age + 1,
      isAlive: !pruned,
      children: newChildren,
    );
  }

  // ── Internal: lateral branch formation ──────────────────────────────

  static List<NaturalBranchState> _tryFormLateralBranches({
    required NaturalBranchState branch,
    required NaturalTreeParameters params,
    required math.Random random,
    required int treeAge,
  }) {
    final results = <NaturalBranchState>[];

    // Number of lateral buds at this node (1 or 2, alternating)
    final budCount = branch.depth == 0 ? (random.nextBool() ? 2 : 1) : 1;

    for (int i = 0; i < budCount; i++) {
      if (random.nextDouble() > params.budBreakProbability) continue;

      // Buds form a few segments behind the tip (simulating the bud zone
      // maintained by apical dominance). The bud zone length is proportional
      // to apical dominance strength.
      final budZoneLength =
          (params.apicalDominance * 4.0).round().clamp(2, 8);
      final budIndex =
          (branch.points.length - 1 - budZoneLength).clamp(0, branch.points.length - 1);

      // Determine which side the branch goes
      final existingCount = branch.children.length;
      final side = existingCount % 2 == 0 ? 1.0 : -1.0;

      // Lateral branch angle: parent angle ± baseBranchAngle + variation
      final angleVariation =
          (random.nextDouble() - 0.5) * params.branchAngleVariation * 2.0;
      final lateralAngle = branch.angle +
          side * params.baseBranchAngle +
          angleVariation;

      // Vigor decreases with depth (apical dominance) and parent vigor
      final depthPenalty =
          1.0 / (1.0 + branch.depth * params.apicalDominance * 1.5);
      final lateralVigor =
          (branch.vigor * depthPenalty * params.apicalDominance * 0.9)
              .clamp(0.05, 0.8);

      // Initial lateral branch: short segment
      final attachPoint = branch.points[budIndex];
      final initialLength = params.dailyGrowthRate * lateralVigor * 1.5;
      final lateralTip = Offset(
        attachPoint.dx + math.cos(lateralAngle) * initialLength,
        attachPoint.dy + math.sin(lateralAngle) * initialLength,
      );

      final lateralId =
          '${branch.id}_${branch.children.length + results.length}';

      results.add(NaturalBranchState(
        id: lateralId,
        parentId: branch.id,
        attachIndex: budIndex,
        points: [attachPoint, lateralTip],
        thicknesses: [
          branch.thicknesses[budIndex] * 0.5,
          params.thicknessGrowthRate * 0.2,
        ],
        angle: lateralAngle,
        vigor: lateralVigor,
        depth: branch.depth + 1,
        age: 0,
      ));
    }

    return results;
  }

  // ── Internal: secondary thickening (pipe model) ─────────────────────

  /// Bottom-up thickness computation. Each branch's cross-sectional area
  /// is proportional to (supported leaf mass)^(1/exponent).
  static NaturalBranchState _applyThickening(
    NaturalBranchState branch,
    NaturalTreeParameters params,
  ) {
    // Process children first (bottom-up)
    final thickenedChildren =
        branch.children.map((c) => _applyThickening(c, params)).toList();

    // Recalculate branch with thickened children
    var current = branch.copyWith(children: thickenedChildren);

    // Supported mass = leaves on this branch + leaves on all descendants
    final supportedMass = current.totalDescendantLeafCount + 1; // +1 for self
    final targetBaseThickness =
        params.thicknessGrowthRate *
        current.age *
        math.pow(supportedMass, 1.0 / params.pipeModelExponent);

    // Update thicknesses along the branch, tapering toward tip
    final newThicknesses = <double>[];
    final speed = params.thickeningSpeed;
    for (int i = 0; i < current.thicknesses.length; i++) {
      final t = current.thicknesses.length > 1
          ? i / (current.thicknesses.length - 1)
          : 0.0;

      // Taper: 0 = base (full thickness), 1 = tip (min thickness)
      final taper = math.pow(1.0 - t, 1.5).toDouble();
      final existingThickness = current.thicknesses[i];

      // Converge toward pipe-model target, not exponential runaway
      final target = targetBaseThickness * taper;
      final newThickness = existingThickness + (target - existingThickness) * speed;
      newThicknesses.add(newThickness.clamp(0.25, double.infinity));
    }

    return current.copyWith(thicknesses: newThicknesses);
  }

  // ── Internal: pruning ───────────────────────────────────────────────

  /// Removes branches that have been below the vigor threshold too long
  /// and have no leaves.
  static NaturalBranchState _pruneDeadBranches(
    NaturalBranchState branch,
    NaturalTreeParameters params,
  ) {
    // First, prune children
    final prunedChildren = branch.children
        .map((c) => _pruneDeadBranches(c, params))
        .where((c) => c.isAlive)
        .toList();

    // A branch dies if it's marked dead OR (no leaves AND all children dead)
    final allChildrenDead =
        branch.children.isNotEmpty && prunedChildren.isEmpty;
    final hasNoLeaves = branch.leaves.isEmpty;
    final shouldDie =
        !branch.isAlive || (hasNoLeaves && allChildrenDead && branch.depth > 0);

    return branch.copyWith(
      children: prunedChildren,
      isAlive: !shouldDie,
    );
  }

  // ── Helpers ─────────────────────────────────────────────────────────

  /// Sigmoid age multiplier: 1.0 at age 0, ~0.5 at maturityAge, → 0 as age→∞.
  static double _sigmoidAgeMultiplier(int age, int maturityAge) {
    if (maturityAge <= 0) return 1.0;
    // Logistic decay: 1 at age=0, 0.5 at age=maturityAge
    final x = (age - maturityAge) / (maturityAge * 0.5);
    return 1.0 / (1.0 + math.exp(x));
  }

  /// Applies gravitropic, phototropic, and plagiotropic adjustments to
  /// the current growth angle. Returns the new angle.
  static double _applyTropisms({
    required double currentAngle,
    required int depth,
    required double parentAngle,
    required NaturalTreeParameters params,
    required math.Random random,
  }) {
    if (depth == 0) {
      // Trunk: purely gravitropic — pull toward straight up
      final diff = _angleDiff(-math.pi / 2, currentAngle);
      final adjustment = diff * params.gravitropicStrength;
      return currentAngle + adjustment;
    }

    // Lateral branches:
    // 1. Plagiotropism pulls toward horizontal
    // 2. Phototropism pulls outward (away from trunk) and slightly upward
    // 3. Weak gravitropism keeps branches from drooping

    final sign = currentAngle > -math.pi / 2 ? 1.0 : -1.0;

    // Target: blend between horizontal and semi-erect based on depth
    final horizontalTarget = sign > 0 ? 0.0 : -math.pi;
    final semiErectTarget = -math.pi / 2 + sign * 0.9; // ~50° from vertical

    final plagioWeight =
        (params.plagiotropicStrength * (depth / 5.0)).clamp(0.0, 0.8);
    final targetAngle = semiErectTarget +
        (horizontalTarget - semiErectTarget) * plagioWeight;

    // Add phototropic outward push
    final photoPush = params.phototropicStrength * sign * 0.3 * (1.0 - plagioWeight);

    // Gentle upward pull
    final upwardPull = params.gravitropicStrength * 0.3;

    double newAngle = currentAngle;

    // Pull toward target (plagiotropism + gravitropism)
    final toTarget = _angleDiff(targetAngle, currentAngle);
    newAngle += toTarget * params.gravitropicStrength * 0.5;

    // Phototropic outward push
    newAngle += photoPush;

    // Gentle upward bias
    final upDiff = _angleDiff(-math.pi / 2, newAngle);
    newAngle += upDiff * upwardPull;

    // Small random jitter simulating micro-environmental variation
    newAngle += (random.nextDouble() - 0.5) * 0.04;

    return newAngle;
  }

  /// Signed shortest angular distance from [from] to [to] (radians).
  static double _angleDiff(double to, double from) {
    var diff = to - from;
    while (diff > math.pi) { diff -= 2 * math.pi; }
    while (diff < -math.pi) { diff += 2 * math.pi; }
    return diff;
  }

  /// Deterministic hash for reproducible per-branch randomness.
  static int _stableHash(String s) {
    var hash = 0;
    for (var i = 0; i < s.length; i++) {
      hash = 0x1fffffff & (hash + s.codeUnitAt(i));
      hash = 0x1fffffff & (hash + ((0x0007ffff & hash) << 10));
      hash = hash ^ (hash >> 6);
    }
    hash = 0x1fffffff & (hash + ((0x03ffffff & hash) << 3));
    hash = hash ^ (hash >> 11);
    return 0x1fffffff & (hash + ((0x00003fff & hash) << 15));
  }
}
