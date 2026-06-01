enum MusicMood {
  classical,   // золоте дерево, елегантне сяйво
  ambient,     // срібно-блакитне, спокійні хвилі
  cinematic,   // яскраве золото, потужні хвилі
  electronic,  // неонові кольори, агресивний візуалізатор
  rock,        // червоно-золоте дерево, сильна реакція
}

extension MusicMoodExt on MusicMood {
  String get label {
    switch (this) {
      case MusicMood.classical:   return 'Classical';
      case MusicMood.ambient:     return 'Ambient';
      case MusicMood.cinematic:   return 'Cinematic';
      case MusicMood.electronic:  return 'Electronic';
      case MusicMood.rock:        return 'Rock';
    }
  }

  String get labelUa {
    switch (this) {
      case MusicMood.classical:   return 'Класика';
      case MusicMood.ambient:     return 'Ембієнт';
      case MusicMood.cinematic:   return 'Кіно';
      case MusicMood.electronic:  return 'Електро';
      case MusicMood.rock:        return 'Рок';
    }
  }

  String get emoji {
    switch (this) {
      case MusicMood.classical:   return '🎼';
      case MusicMood.ambient:     return '🌙';
      case MusicMood.cinematic:   return '🎬';
      case MusicMood.electronic:  return '⚡';
      case MusicMood.rock:        return '🎸';
    }
  }
}
