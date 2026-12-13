enum TransactionKind { deposit, withdrawal }

enum AllocationMovementKind { allocate, release }

enum AllocationMovementSource { manual, preset, archive, migration }

const maxSafeCentavos = 9007199254740991;

class GoalAllocationMovement {
  const GoalAllocationMovement({
    required this.id,
    required this.goalId,
    required this.kind,
    required this.amountCentavos,
    required this.date,
    required this.source,
  });

  final String id;
  final String goalId;
  final AllocationMovementKind kind;
  final int amountCentavos;
  final DateTime date;
  final AllocationMovementSource source;

  int get signedAmountCentavos =>
      kind == AllocationMovementKind.allocate
      ? amountCentavos
      : -amountCentavos;

  Map<String, Object?> toJson() => {
    'id': id,
    'goalId': goalId,
    'kind': kind.name,
    'amountCentavos': amountCentavos,
    'date': date.toIso8601String(),
    'source': source.name,
  };

  factory GoalAllocationMovement.fromJson(Map<String, Object?> json) {
    final kind = AllocationMovementKind.values.where(
      (value) => value.name == json['kind'],
    );
    final source = AllocationMovementSource.values.where(
      (value) => value.name == json['source'],
    );
    final amount = json['amountCentavos'];
    if (json['id'] is! String ||
        json['goalId'] is! String ||
        kind.isEmpty ||
        source.isEmpty ||
        amount is! int ||
        amount <= 0 ||
        amount > maxSafeCentavos ||
        json['date'] is! String) {
      throw const FormatException('A saved goal allocation is invalid.');
    }
    return GoalAllocationMovement(
      id: json['id']! as String,
      goalId: json['goalId']! as String,
      kind: kind.first,
      amountCentavos: amount,
      date: DateTime.parse(json['date']! as String),
      source: source.first,
    );
  }
}

class SavingsTransaction {
  const SavingsTransaction({
    required this.id,
    required this.kind,
    required this.amountCentavos,
    required this.category,
    required this.date,
    this.goalId,
    this.note = '',
  });

  final String id;
  final TransactionKind kind;
  final int amountCentavos;
  final String category;
  final DateTime date;
  final String? goalId;
  final String note;

  int get signedAmountCentavos =>
      kind == TransactionKind.deposit ? amountCentavos : -amountCentavos;

  Map<String, Object?> toJson() => {
    'id': id,
    'kind': kind.name,
    'amountCentavos': amountCentavos,
    'category': category,
    'date': date.toIso8601String(),
    'goalId': goalId,
    'note': note,
  };

  factory SavingsTransaction.fromJson(Map<String, Object?> json) {
    final kindValue = json['kind'];
    final kind = TransactionKind.values.where((value) => value.name == kindValue);
    final amount = json['amountCentavos'];
    final dateValue = json['date'];
    if (kind.isEmpty ||
        amount is! int ||
        amount <= 0 ||
        dateValue is! String ||
        json['id'] is! String ||
        json['category'] is! String ||
        (json['goalId'] != null && json['goalId'] is! String) ||
        (json['note'] != null && json['note'] is! String)) {
      throw const FormatException('A saved transaction is invalid.');
    }
    return SavingsTransaction(
      id: json['id']! as String,
      kind: kind.first,
      amountCentavos: amount,
      category: json['category']! as String,
      date: DateTime.parse(dateValue),
      goalId: json['goalId'] as String?,
      note: json['note'] as String? ?? '',
    );
  }
}

class SavingsGoal {
  const SavingsGoal({
    required this.id,
    required this.name,
    required this.targetCentavos,
    required this.createdAt,
    this.targetDate,
    this.description = '',
    this.isPaused = false,
    this.isArchived = false,
  });

  final String id;
  final String name;
  final int targetCentavos;
  final DateTime createdAt;
  final DateTime? targetDate;
  final String description;
  final bool isPaused;
  final bool isArchived;

  SavingsGoal copyWith({
    String? name,
    int? targetCentavos,
    DateTime? targetDate,
    String? description,
    bool? isPaused,
    bool? isArchived,
    bool clearTargetDate = false,
  }) => SavingsGoal(
    id: id,
    name: name ?? this.name,
    targetCentavos: targetCentavos ?? this.targetCentavos,
    createdAt: createdAt,
    targetDate: clearTargetDate ? null : targetDate ?? this.targetDate,
    description: description ?? this.description,
    isPaused: isPaused ?? this.isPaused,
    isArchived: isArchived ?? this.isArchived,
  );

  Map<String, Object?> toJson() => {
    'id': id,
    'name': name,
    'targetCentavos': targetCentavos,
    'createdAt': createdAt.toIso8601String(),
    'targetDate': targetDate?.toIso8601String(),
    'description': description,
    'isPaused': isPaused,
    'isArchived': isArchived,
  };

  factory SavingsGoal.fromJson(Map<String, Object?> json) {
    final target = json['targetCentavos'];
    if (json['id'] is! String ||
        json['name'] is! String ||
        target is! int ||
        target <= 0 ||
        json['createdAt'] is! String ||
        (json['targetDate'] != null && json['targetDate'] is! String) ||
        (json['description'] != null && json['description'] is! String) ||
        (json['isPaused'] != null && json['isPaused'] is! bool) ||
        (json['isArchived'] != null && json['isArchived'] is! bool)) {
      throw const FormatException('A saved savings goal is invalid.');
    }
    return SavingsGoal(
      id: json['id']! as String,
      name: json['name']! as String,
      targetCentavos: target,
      createdAt: DateTime.parse(json['createdAt']! as String),
      targetDate: json['targetDate'] == null
          ? null
          : DateTime.parse(json['targetDate']! as String),
      description: json['description'] as String? ?? '',
      isPaused: json['isPaused'] as bool? ?? false,
      isArchived: json['isArchived'] as bool? ?? false,
    );
  }
}
