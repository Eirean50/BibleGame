enum StoryChapter {
  prologue('Prologue', 'war'),
  creation('Creation', 'intro'),
  noah('Noah', 'noah'),
  flood('Flood', 'flood'),
  gathering('Gathering', 'gathering');

  const StoryChapter(this.label, this.route);
  final String label;
  final String route;
}
