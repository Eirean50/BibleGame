import 'dart:ui';

/// Biblical summaries and the game's prologue roles, with passage references.
/// References identify the biblical account, not the appearance of the artwork.
class AlmanacCharacter {
  const AlmanacCharacter(
    this.id,
    this.name,
    this.role,
    this.chapter,
    this.description,
    this.references,
    this.asset,
    this.crop,
  );
  final String id, name, role, chapter, description, asset;
  final List<String> references;

  /// Normalized source rectangle within an existing game sprite sheet.
  final Rect crop;
}

const almanacCharacters = [
  AlmanacCharacter(
    'angels',
    'Angels',
    'Heavenly servants of God',
    'Before Creation',
    'Angels serve God. Hebrews describes them as ministering spirits sent to serve those who will inherit salvation.\n\n'
        'In the game’s prologue, they stand with Michael against the rebellion. Revelation describes Michael and his angels fighting the dragon.',
    ['Hebrews 1:14', 'Revelation 12:7–9'],
    'prepared/angel_avatar.png',
    Rect.fromLTWH(.67, .13, .13, .34),
  ),
  AlmanacCharacter(
    'devils',
    'Devils',
    'The rebel angels',
    'Before Creation',
    'These enemies in the prologue represent the angels who follow Satan. Revelation describes the dragon and his angels fighting Michael and his angels.\n\n'
        'The dragon, identified as the Devil and Satan, is defeated and cast down to the earth with his angels.',
    ['Revelation 12:7–9'],
    'prepared/devil.png',
    Rect.fromLTWH(.18, .60, .15, .36),
  ),
  AlmanacCharacter(
    'michael',
    'St. Michael',
    'The archangel',
    'Before Creation',
    'Michael is called the archangel in Jude. In Revelation, he leads his angels in battle against the dragon and its angels, who lose their place in heaven.\n\n'
        'In the game’s prologue, Michael is the defender who leads the heavenly angels.',
    ['Jude 1:9', 'Revelation 12:7–9'],
    'prepared/michaelfight.png',
    Rect.fromLTWH(60 / 2752, 65 / 1536, 455 / 2752, 470 / 1536),
  ),
  AlmanacCharacter(
    'lucifer',
    'Lucifer',
    'Leader of the rebellion',
    'Before Creation',
    'The game’s prologue portrays Lucifer as the fallen rebel opposing God. Revelation names the adversary the Devil and Satan, the deceiver who is cast down with his angels.\n\n'
        'The name Lucifer appears in the King James translation of Isaiah 14:12, within a passage addressed to the king of Babylon.',
    ['Revelation 12:7–9', 'Isaiah 14:4, 12 (KJV)'],
    'prepared/devil.png',
    Rect.fromLTWH(.67, .12, .13, .35),
  ),
  AlmanacCharacter(
    'adam',
    'Adam',
    'The first man',
    'Eden',
    'God formed Adam from the ground and gave him life. Adam was placed in Eden to cultivate and care for the garden.\n\n'
        'He ate the forbidden fruit after Eve gave it to him. God sent him out of Eden to work the ground.',
    ['Genesis 2:7, 15–17', 'Genesis 3:6, 17–19, 23'],
    'prepared/sadadameve-solid.png',
    Rect.fromLTWH(.13, .23, .22, .72),
  ),
  AlmanacCharacter(
    'eve',
    'Eve',
    'The first woman',
    'Eden',
    'God made Eve from Adam’s rib to be his partner. The serpent deceived her, and she ate the forbidden fruit and gave some to Adam.\n\n'
        'Adam named her Eve because she would become the mother of all the living.',
    ['Genesis 2:18–23', 'Genesis 3:1–6, 13, 20'],
    'prepared/sadadameve-solid.png',
    Rect.fromLTWH(.69, .30, .19, .65),
  ),
  AlmanacCharacter(
    'jesus',
    'Jesus',
    'The Alpha and the Omega',
    'Eden',
    'Why is Jesus in the Old Testament, you wonder? Well, Jesus said, “Before Abraham was, I am” — John 8:58.\n\n'
        'For he is “the Alpha and the Omega, the beginning and the end” — Revelation 22:13.\n\n'
        'He and the Father are one: “I and my Father are one” — John 10:30.',
    ['John 8:58', 'Revelation 22:13', 'John 10:30'],
    'prepared/jesuswalking-solid.png',
    Rect.fromLTWH(.05, .09, .11, .41),
  ),
  AlmanacCharacter(
    'serpent',
    'The Serpent',
    'The deceiver in Eden',
    'Eden',
    'The serpent challenges God’s command and deceives Eve about the forbidden fruit. God curses the serpent after the humans disobey.',
    ['Genesis 3:1–6, 13–15'],
    'prepared/snake.png',
    Rect.fromLTWH(.02, .14, .16, .24),
  ),
  AlmanacCharacter(
    'cherubim',
    'The Cherubim',
    'Guardians of Eden',
    'Eden',
    'After the humans leave Eden, God stations cherubim and a turning, flaming sword to guard the way to the tree of life.',
    ['Genesis 3:22–24'],
    'AngelsSpriteSheetNew.png',
    Rect.fromLTWH(0, 0, .125, 1),
  ),
  AlmanacCharacter(
    'noah',
    'Noah',
    'The ark builder',
    'Noah’s family',
    'Noah found favor with God and lived faithfully in a violent world. God told him to build an ark, and Noah obeyed.\n\n'
        'His wife, three sons, and their wives entered the ark with him. After the flood, God established a covenant with Noah and all living creatures.',
    ['Genesis 6:8–22', 'Genesis 7:13', 'Genesis 9:8–17'],
    'prepared/noahstatic-clean.png',
    Rect.fromLTWH(0, 0, 1, 1),
  ),
  AlmanacCharacter(
    'shem',
    'Shem',
    'A son of Noah',
    'Noah’s family',
    'Shem entered the ark with his wife, his parents, and his brothers’ families. They survived the flood together.\n\n'
        'Later, Shem and Japheth respectfully covered their father. Genesis 10 names Elam, Ashur, Arphaxad, Lud, and Aram as Shem’s sons.',
    ['Genesis 6:10; 7:13', 'Genesis 9:23', 'Genesis 10:22'],
    'prepared/shehampeth-clean.png',
    Rect.fromLTWH(.05, .11, .20, .87),
  ),
  AlmanacCharacter(
    'ham',
    'Ham',
    'A son of Noah',
    'Noah’s family',
    'Ham was one of Noah’s three sons. He and his wife entered the ark with the rest of Noah’s family and survived the flood.\n\n'
        'Genesis names Cush, Egypt (Mizraim), Put, and Canaan as Ham’s sons.',
    ['Genesis 6:10; 7:13', 'Genesis 9:18', 'Genesis 10:6'],
    'prepared/shehampeth-clean.png',
    Rect.fromLTWH(.54, .11, .22, .87),
  ),
  AlmanacCharacter(
    'japheth',
    'Japheth',
    'A son of Noah',
    'Noah’s family',
    'Japheth and his wife were among the family members who entered the ark. After the flood, he and Shem respectfully covered their father.\n\n'
        'Genesis 10 traces several peoples and their territories through Japheth’s descendants.',
    ['Genesis 6:10; 7:13', 'Genesis 9:23', 'Genesis 10:2–5'],
    'prepared/shehampeth-clean.png',
    Rect.fromLTWH(.77, .10, .20, .88),
  ),
];

const almanacSources = [
  'https://www.biblegateway.com/passage/?search=Hebrews+1:14&version=KJV',
  'https://www.biblegateway.com/passage/?search=Jude+1:9&version=KJV',
  'https://www.biblegateway.com/passage/?search=Revelation+12:7-9&version=KJV',
  'https://www.biblegateway.com/passage/?search=Isaiah+14:4,12&version=KJV',
  'https://www.biblegateway.com/passage/?search=John+8:58,10:30&version=KJV',
  'https://www.biblegateway.com/passage/?search=Revelation+22:13&version=KJV',
  'https://www.biblegateway.com/passage/?search=Genesis+2-3&version=NIV',
  'https://www.biblegateway.com/passage/?search=Genesis+6-9&version=NIV',
  'https://www.biblegateway.com/passage/?search=Genesis+10&version=NIV',
];
