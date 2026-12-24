import 'dart:ui';
import 'package:silva/models/tree/tree_state.dart' show LeafState, FlowerState;

/// A single branch axis in the natural-growth tree.
///
/// Unlike the original [BranchState] which is a single Bezier curve, this
/// branch is a polyline — a chain of points accumulated day by day as the
/// apical bud extends. Child branches attach at specific point indices
/// (where lateral buds broke).
class NaturalBranchState {
  final String id;
  final String? parentId;

  /// Index into the parent's [points] list where this branch attaches.
  final int attachIndex;

  /// The skeleton points. Index 0 is the attachment point (or trunk base),
  /// the last element is the current growing tip.
  final List<Offset> points;

  /// Thickness at each corresponding point in [points].
  final List<double> thicknesses;

  /// Current growth direction at the tip (radians).
  final double angle;

  /// Growth vigor of the apical bud at the tip (0–1).
  final double vigor;

  /// Days this branch's apical bud has stayed below the pruning threshold.
  final int lowVigorDays;

  final int depth;
  final int age; // days since this branch started growing
  final bool isAlive;

  final List<NaturalBranchState> children;
  final List<LeafState> leaves;
  final List<FlowerState> flowers;

  const NaturalBranchState({
    required this.id,
    this.parentId,
    required this.attachIndex,
    required this.points,
    required this.thicknesses,
    required this.angle,
    required this.vigor,
    this.lowVigorDays = 0,
    required this.depth,
    required this.age,
    this.isAlive = true,
    this.children = const [],
    this.leaves = const [],
    this.flowers = const [],
  });

  Offset get tip => points.last;
  Offset get base => points.first;
  int get pointCount => points.length;

  NaturalBranchState copyWith({
    String? id,
    String? parentId,
    int? attachIndex,
    List<Offset>? points,
    List<double>? thicknesses,
    double? angle,
    double? vigor,
    int? lowVigorDays,
    int? depth,
    int? age,
    bool? isAlive,
    List<NaturalBranchState>? children,
    List<LeafState>? leaves,
    List<FlowerState>? flowers,
  }) {
    return NaturalBranchState(
      id: id ?? this.id,
      parentId: parentId ?? this.parentId,
      attachIndex: attachIndex ?? this.attachIndex,
      points: points ?? this.points,
      thicknesses: thicknesses ?? this.thicknesses,
      angle: angle ?? this.angle,
      vigor: vigor ?? this.vigor,
      lowVigorDays: lowVigorDays ?? this.lowVigorDays,
      depth: depth ?? this.depth,
      age: age ?? this.age,
      isAlive: isAlive ?? this.isAlive,
      children: children ?? this.children,
      leaves: leaves ?? this.leaves,
      flowers: flowers ?? this.flowers,
    );
  }

  List<NaturalBranchState> getAllBranches() {
    final result = <NaturalBranchState>[this];
    for (final child in children) {
      result.addAll(child.getAllBranches());
    }
    return result;
  }

  List<LeafState> getAllLeaves() {
    final result = <LeafState>[...leaves];
    for (final child in children) {
      result.addAll(child.getAllLeaves());
    }
    return result;
  }

  List<FlowerState> getAllFlowers() {
    final result = <FlowerState>[...flowers];
    for (final child in children) {
      result.addAll(child.getAllFlowers());
    }
    return result;
  }

  int get totalDescendantLeafCount {
    int count = leaves.length;
    for (final child in children) {
      count += child.totalDescendantLeafCount;
    }
    return count;
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'parentId': parentId,
        'attachIndex': attachIndex,
        'points': points
            .map((p) => {'dx': p.dx, 'dy': p.dy})
            .toList(),
        'thicknesses': thicknesses,
        'angle': angle,
        'vigor': vigor,
        'lowVigorDays': lowVigorDays,
        'depth': depth,
        'age': age,
        'isAlive': isAlive,
        'children': children.map((c) => c.toJson()).toList(),
        'leaves': leaves.map((l) => l.toJson()).toList(),
        'flowers': flowers.map((f) => f.toJson()).toList(),
      };

  factory NaturalBranchState.fromJson(Map<String, dynamic> json) {
    return NaturalBranchState(
      id: json['id'] as String,
      parentId: json['parentId'] as String?,
      attachIndex: json['attachIndex'] as int,
      points: (json['points'] as List)
          .map((p) => Offset(
                (p['dx'] as num).toDouble(),
                (p['dy'] as num).toDouble(),
              ))
          .toList(),
      thicknesses: (json['thicknesses'] as List)
          .map((t) => (t as num).toDouble())
          .toList(),
      angle: (json['angle'] as num).toDouble(),
      vigor: (json['vigor'] as num).toDouble(),
      lowVigorDays: json['lowVigorDays'] as int? ?? 0,
      depth: json['depth'] as int,
      age: json['age'] as int,
      isAlive: json['isAlive'] as bool? ?? true,
      children: (json['children'] as List?)
              ?.map((c) =>
                  NaturalBranchState.fromJson(c as Map<String, dynamic>))
              .toList() ??
          [],
      leaves: (json['leaves'] as List?)
              ?.map((l) => LeafState.fromJson(l as Map<String, dynamic>))
              .toList() ??
          [],
      flowers: (json['flowers'] as List?)
              ?.map((f) => FlowerState.fromJson(f as Map<String, dynamic>))
              .toList() ??
          [],
    );
  }
}

/// Top-level state for a nature-inspired tree that grows day by day.
class NaturalTreeState {
  final int age; // total days since seedling
  final double treeSize; // canvas size used for coordinate scaling
  final NaturalBranchState trunk;

  const NaturalTreeState({
    required this.age,
    required this.treeSize,
    required this.trunk,
  });

  NaturalTreeState copyWith({
    int? age,
    double? treeSize,
    NaturalBranchState? trunk,
  }) {
    return NaturalTreeState(
      age: age ?? this.age,
      treeSize: treeSize ?? this.treeSize,
      trunk: trunk ?? this.trunk,
    );
  }

  double getGrowthLevel() => (age * 0.0033).clamp(0.0, 1.0);

  List<NaturalBranchState> getAllBranches() => trunk.getAllBranches();
  List<LeafState> getAllLeaves() => trunk.getAllLeaves();
  List<FlowerState> getAllFlowers() => trunk.getAllFlowers();
  int get totalLeafCount => trunk.totalDescendantLeafCount;

  int get branchCount => getAllBranches().length;

  Map<String, dynamic> toJson() => {
        'age': age,
        'treeSize': treeSize,
        'trunk': trunk.toJson(),
      };

  factory NaturalTreeState.fromJson(Map<String, dynamic> json) {
    return NaturalTreeState(
      age: json['age'] as int,
      treeSize: (json['treeSize'] as num).toDouble(),
      trunk: NaturalBranchState.fromJson(
          json['trunk'] as Map<String, dynamic>),
    );
  }
}
