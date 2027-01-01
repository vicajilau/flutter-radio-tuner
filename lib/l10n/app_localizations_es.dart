// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get searchPlaceholder => 'Buscar emisoras';

  @override
  String get favoriteStations => 'Favoritas';

  @override
  String get recentlyPlayed => 'Recientes';

  @override
  String get recommendedStations => 'Recomendadas';

  @override
  String get searchResults => 'Resultados de búsqueda';

  @override
  String get selectGenreToExplore =>
      'Selecciona un género para empezar a explorar';

  @override
  String get noFavoritesYet => 'Aún no hay emisoras favoritas';

  @override
  String get favoritesSubtitle => 'Tus emisoras favoritas aparecerán aquí';

  @override
  String get noRecentlyPlayed => 'No hay emisoras escuchadas recientemente';

  @override
  String get recentlyPlayedSubtitle =>
      'Las emisoras que escuches aparecerán aquí';

  @override
  String get noRecommended => 'No hay emisoras recomendadas';

  @override
  String get recommendedSubtitle => 'Vuelve más tarde para ver recomendaciones';

  @override
  String get nowStreaming => 'EN DIRECTO';

  @override
  String get noStationSelected => 'Ninguna emisora seleccionada.';

  @override
  String sleepIn(String time) {
    return 'Apagar en $time';
  }

  @override
  String get noWebsite => 'No hay sitio web disponible para esta emisora.';

  @override
  String get invalidWebsite => 'URL del sitio web de la emisora inválida.';

  @override
  String couldNotOpen(String url) {
    return 'No se pudo abrir: $url';
  }

  @override
  String get clearSearchAndFilters => 'Limpiar búsqueda y género';

  @override
  String noStationsFoundForQuery(String query) {
    return 'No se encontraron emisoras que coincidan con \"$query\"';
  }

  @override
  String noStationsFoundForCategory(String tag) {
    return 'No se encontraron emisoras en la categoría \"$tag\"';
  }

  @override
  String get noStationsFoundForFilters =>
      'No se encontraron emisoras que coincidan con los filtros actuales';

  @override
  String get sleepTimer => 'TEMPORIZADOR';

  @override
  String get sleepTimerSubtitle =>
      'Detener reproducción automáticamente tras transcurrir el tiempo';

  @override
  String get cancel => 'Cancelar';

  @override
  String get connecting => 'Conectando...';

  @override
  String get buffering => 'Búfer...';

  @override
  String get playingLive => 'Transmitiendo en vivo';

  @override
  String get paused => 'Pausado';

  @override
  String get bufferingStream => 'Búfer de transmisión...';

  @override
  String get resolvingNodes => 'Sintonizando...';

  @override
  String get connectionError => 'Error de conexión';

  @override
  String get loadFailed =>
      'No se han podido cargar las radios. Comprueba tu conexión.';

  @override
  String get searchFailed => 'La búsqueda ha fallado. Inténtalo de nuevo.';

  @override
  String get refreshFailed =>
      'No se ha podido actualizar. Se muestran los datos guardados.';

  @override
  String get noStationsFound => 'No se encontraron emisoras';

  @override
  String get searchEmptySubtitle =>
      'Intenta buscar un nombre, género o etiqueta diferente.';

  @override
  String get noStationsAvailable =>
      'No hay emisoras disponibles en este momento.';

  @override
  String get retryConnection => 'Reintentar conexión';

  @override
  String get about => 'Acerca de';

  @override
  String get aboutPlace => 'Un pueblo de Soria';

  @override
  String get aboutStory =>
      'Un pueblo de casas de piedra, dedicado al pastoreo y la ganadería, donde a día de hoy sigue sin haber cobertura. Allí eran pastores los de la familia de quien ha creado esta app, y esta radio lleva su nombre como un pequeño homenaje a ellos.';

  @override
  String get aboutWish =>
      'Que te acompañe: de día con la radio, y de noche con los sonidos del campo.';

  @override
  String get loadingMoreStations => 'Cargando más emisoras...';

  @override
  String get loadMoreFailed => 'No se han podido cargar más emisoras';

  @override
  String get retry => 'Reintentar';

  @override
  String get noMoreStations => 'No hay más emisoras';

  @override
  String get privacyPolicy => 'Política de privacidad';

  @override
  String get reset => 'Restablecer';

  @override
  String get noInternet => 'Sin conexión a internet';

  @override
  String get reconnecting => 'Reconectando...';

  @override
  String get streamOffline =>
      'No se puede reproducir esta emisora. La transmisión podría estar fuera de línea.';

  @override
  String get wholeWorld => 'Todo el mundo';

  @override
  String get searchCountry => 'Buscar país';

  @override
  String get countriesUnavailable =>
      'No se ha podido cargar la lista de países';

  @override
  String get searchWorldwide => 'Buscar en todo el mundo';

  @override
  String get addToFavorites => 'Añadir a favoritas';

  @override
  String get removeFromFavorites => 'Quitar de favoritas';

  @override
  String get removeFromRecent => 'Quitar de recientes';

  @override
  String get nightSounds => 'Sonidos de la noche';

  @override
  String get nightHint => 'Toca el paisaje para escuchar';

  @override
  String get soundRain => 'Lluvia';

  @override
  String get soundCampfire => 'Hoguera';

  @override
  String get soundStream => 'Arroyo';

  @override
  String get soundWind => 'Viento';

  @override
  String get soundFrogs => 'Ranas';

  @override
  String get soundCrickets => 'Grillos';

  @override
  String get soundLevels => 'Volumen de cada sonido';

  @override
  String get soundThunder => 'Truenos';

  @override
  String get soundOwls => 'Búhos';

  @override
  String get lastMix => 'Como la última vez';

  @override
  String get saveMix => 'Guardar mezcla';

  @override
  String mixNumber(int number) {
    return 'Mezcla $number';
  }

  @override
  String get mixOptions => 'Opciones de la mezcla';

  @override
  String get renameMix => 'Cambiar nombre';

  @override
  String get replaceMix => 'Guardar aquí lo que suena';

  @override
  String get deleteMix => 'Borrar';

  @override
  String get save => 'Guardar';
}
