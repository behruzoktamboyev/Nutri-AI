class IngredientsPageArgs {
  const IngredientsPageArgs({
    this.preselectedIds = const [],
    this.unmatchedTerms = const [],
    this.autoMix = false,
  });

  final List<String> preselectedIds;
  final List<String> unmatchedTerms;
  final bool autoMix;
}
