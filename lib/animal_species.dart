enum GatheringSpecies {
  lions('Lions', 'Lions live in family groups called prides.', 'lion'),
  elephants(
    'Elephants',
    'Flapping their big ears helps elephants cool down.',
    'elephant',
  ),
  giraffes('Giraffes', 'Giraffes are the tallest animals on land!', 'giraffe'),
  deer(
    'Deer',
    'Deer shed their bony antlers and grow a new set each year.',
    'goat-and-sheep',
  ),
  sheep('Lamb', 'Jesus is the Lamb of God.', 'goat-and-sheep'),
  birds(
    'Doves',
    'Dove is the symbol of the Holy Spirit',
    'birds',
  );

  const GatheringSpecies(this.label, this.funFact, this._sourcePage);
  final String label;
  final String funFact;
  final String _sourcePage;
  String get factSource =>
      'https://animals.sandiegozoo.org/animals/$_sourcePage';
}
