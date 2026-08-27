enum SpendCategory {
  food,
  travel,
  bills,
  shopping,
  health,
  fun,
  salary,
  freelance,
  other,
}

extension SpendCategoryX on SpendCategory {
  String get label {
    switch (this) {
      case SpendCategory.food:
        return 'Food';
      case SpendCategory.travel:
        return 'Travel';
      case SpendCategory.bills:
        return 'Bills';
      case SpendCategory.shopping:
        return 'Shopping';
      case SpendCategory.health:
        return 'Health';
      case SpendCategory.fun:
        return 'Fun';
      case SpendCategory.salary:
        return 'Salary';
      case SpendCategory.freelance:
        return 'Freelance';
      case SpendCategory.other:
        return 'Other';
    }
  }

  bool get isIncome =>
      this == SpendCategory.salary || this == SpendCategory.freelance;
}
