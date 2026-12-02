enum StoryChapter {
  prologue('Prologue', 'war'),
  creation('Creation', 'intro'),
  noah('Noah', 'noah'),
  flood('Flood', 'flood');

  const StoryChapter(this.label, this.route);
  final String label;
  final String route;
}
