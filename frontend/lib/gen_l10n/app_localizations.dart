import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ca.dart';
import 'app_localizations_en.dart';
import 'app_localizations_es.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'gen_l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ca'),
    Locale('en'),
    Locale('es'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In ca, this message translates to:
  /// **'L\'APLEC'**
  String get appTitle;

  /// No description provided for @tabInici.
  ///
  /// In ca, this message translates to:
  /// **'Inici'**
  String get tabInici;

  /// No description provided for @tabDescobrir.
  ///
  /// In ca, this message translates to:
  /// **'Descobrir'**
  String get tabDescobrir;

  /// No description provided for @tabMapa.
  ///
  /// In ca, this message translates to:
  /// **'Mapa'**
  String get tabMapa;

  /// No description provided for @tabAlbumCultural.
  ///
  /// In ca, this message translates to:
  /// **'Àlbum cultural'**
  String get tabAlbumCultural;

  /// No description provided for @tabPerfil.
  ///
  /// In ca, this message translates to:
  /// **'Perfil'**
  String get tabPerfil;

  /// No description provided for @emailONomUsuari.
  ///
  /// In ca, this message translates to:
  /// **'Correu electrònic o nom d\'usuari'**
  String get emailONomUsuari;

  /// No description provided for @contrasenya.
  ///
  /// In ca, this message translates to:
  /// **'Contrasenya'**
  String get contrasenya;

  /// No description provided for @campObligatori.
  ///
  /// In ca, this message translates to:
  /// **'El camp és obligatori'**
  String get campObligatori;

  /// No description provided for @minim8Caracters.
  ///
  /// In ca, this message translates to:
  /// **'Mínim 8 caràcters'**
  String get minim8Caracters;

  /// No description provided for @oblidesLaContrasenya.
  ///
  /// In ca, this message translates to:
  /// **'Heu oblidat la contrasenya?'**
  String get oblidesLaContrasenya;

  /// No description provided for @proxIamentDisponible.
  ///
  /// In ca, this message translates to:
  /// **'Pròximament disponible'**
  String get proxIamentDisponible;

  /// No description provided for @recuperarContrasenya.
  ///
  /// In ca, this message translates to:
  /// **'Recuperar contrasenya'**
  String get recuperarContrasenya;

  /// No description provided for @recuperarContrasenyaDescripcio.
  ///
  /// In ca, this message translates to:
  /// **'Introdueix el correu del teu compte i t\'enviarem un codi de 6 dígits.'**
  String get recuperarContrasenyaDescripcio;

  /// No description provided for @enviarCodi.
  ///
  /// In ca, this message translates to:
  /// **'Enviar codi'**
  String get enviarCodi;

  /// No description provided for @codiRecuperacio.
  ///
  /// In ca, this message translates to:
  /// **'Codi de verificació'**
  String get codiRecuperacio;

  /// No description provided for @codiRecuperacioHint.
  ///
  /// In ca, this message translates to:
  /// **'000000'**
  String get codiRecuperacioHint;

  /// No description provided for @restablirContrasenya.
  ///
  /// In ca, this message translates to:
  /// **'Restablir contrasenya'**
  String get restablirContrasenya;

  /// No description provided for @restablirContrasenyaDescripcio.
  ///
  /// In ca, this message translates to:
  /// **'Introdueix el codi que has rebut i la nova contrasenya.'**
  String get restablirContrasenyaDescripcio;

  /// No description provided for @emailRecuperacioEnviat.
  ///
  /// In ca, this message translates to:
  /// **'Si el correu està registrat, rebràs un codi aviat.'**
  String get emailRecuperacioEnviat;

  /// No description provided for @ultimCodiRecuperacio.
  ///
  /// In ca, this message translates to:
  /// **'Si demanes el codi diverses vegades, només val el de l\'últim correu.'**
  String get ultimCodiRecuperacio;

  /// No description provided for @reenviarCodi.
  ///
  /// In ca, this message translates to:
  /// **'Reenviar codi'**
  String get reenviarCodi;

  /// No description provided for @codiReenviat.
  ///
  /// In ca, this message translates to:
  /// **'Hem enviat un codi nou al teu correu.'**
  String get codiReenviat;

  /// No description provided for @contrasenyaRestablerta.
  ///
  /// In ca, this message translates to:
  /// **'Contrasenya restablerta. Ja pots iniciar sessió.'**
  String get contrasenyaRestablerta;

  /// No description provided for @codiInvalidOExpirat.
  ///
  /// In ca, this message translates to:
  /// **'Codi invàlid o caducat.'**
  String get codiInvalidOExpirat;

  /// No description provided for @introdueixEmailValid.
  ///
  /// In ca, this message translates to:
  /// **'Introdueix un correu electrònic vàlid.'**
  String get introdueixEmailValid;

  /// No description provided for @tornarAlLogin.
  ///
  /// In ca, this message translates to:
  /// **'Tornar a l\'inici de sessió'**
  String get tornarAlLogin;

  /// No description provided for @entrar.
  ///
  /// In ca, this message translates to:
  /// **'Entrar'**
  String get entrar;

  /// No description provided for @oDivider.
  ///
  /// In ca, this message translates to:
  /// **'o'**
  String get oDivider;

  /// No description provided for @continuaAmbGoogle.
  ///
  /// In ca, this message translates to:
  /// **'Continua amb Google'**
  String get continuaAmbGoogle;

  /// No description provided for @noTensCompte.
  ///
  /// In ca, this message translates to:
  /// **'No tens compte? '**
  String get noTensCompte;

  /// No description provided for @registrat.
  ///
  /// In ca, this message translates to:
  /// **'Registra\'t'**
  String get registrat;

  /// No description provided for @errorInici.
  ///
  /// In ca, this message translates to:
  /// **'Ha fallat l\'inici de sessió'**
  String get errorInici;

  /// No description provided for @registrarse.
  ///
  /// In ca, this message translates to:
  /// **'Registrar-se'**
  String get registrarse;

  /// No description provided for @creaUnCompte.
  ///
  /// In ca, this message translates to:
  /// **'Crea un compte per començar.'**
  String get creaUnCompte;

  /// No description provided for @correuElectronic.
  ///
  /// In ca, this message translates to:
  /// **'Correu electrònic'**
  String get correuElectronic;

  /// No description provided for @nomDUsuari.
  ///
  /// In ca, this message translates to:
  /// **'Nom d\'usuari'**
  String get nomDUsuari;

  /// No description provided for @confirmarContrasenya.
  ///
  /// In ca, this message translates to:
  /// **'Confirmar contrasenya'**
  String get confirmarContrasenya;

  /// No description provided for @minim3Caracters.
  ///
  /// In ca, this message translates to:
  /// **'Mínim 3 caràcters'**
  String get minim3Caracters;

  /// No description provided for @nomesLletresXifresGuioBaix.
  ///
  /// In ca, this message translates to:
  /// **'Només lletres, xifres i guions baixos'**
  String get nomesLletresXifresGuioBaix;

  /// No description provided for @nomUsuariDisponible.
  ///
  /// In ca, this message translates to:
  /// **'Nom d\'usuari disponible'**
  String get nomUsuariDisponible;

  /// No description provided for @nomUsuariJaEnUs.
  ///
  /// In ca, this message translates to:
  /// **'Aquest nom d\'usuari ja s\'utilitza'**
  String get nomUsuariJaEnUs;

  /// No description provided for @contrasenyaFeble.
  ///
  /// In ca, this message translates to:
  /// **'Feble'**
  String get contrasenyaFeble;

  /// No description provided for @contrasenyaRegular.
  ///
  /// In ca, this message translates to:
  /// **'Regular'**
  String get contrasenyaRegular;

  /// No description provided for @contrasenyaBona.
  ///
  /// In ca, this message translates to:
  /// **'Bona'**
  String get contrasenyaBona;

  /// No description provided for @contrasenyaForta.
  ///
  /// In ca, this message translates to:
  /// **'Forta'**
  String get contrasenyaForta;

  /// No description provided for @omplisTotsElsCamps.
  ///
  /// In ca, this message translates to:
  /// **'Si us plau, omple tots els camps.'**
  String get omplisTotsElsCamps;

  /// No description provided for @nomUsuariMinim3Chars.
  ///
  /// In ca, this message translates to:
  /// **'El nom d\'usuari ha de tenir almenys 3 caràcters.'**
  String get nomUsuariMinim3Chars;

  /// No description provided for @nomUsuariFormatInvalid.
  ///
  /// In ca, this message translates to:
  /// **'El nom d\'usuari només pot contenir lletres, xifres i guions baixos.'**
  String get nomUsuariFormatInvalid;

  /// No description provided for @contrasenyesNoCoincideixen.
  ///
  /// In ca, this message translates to:
  /// **'Les contrasenyes no coincideixen.'**
  String get contrasenyesNoCoincideixen;

  /// No description provided for @contrasenyaMinim8Chars.
  ///
  /// In ca, this message translates to:
  /// **'La contrasenya ha de tenir almenys 8 caràcters.'**
  String get contrasenyaMinim8Chars;

  /// No description provided for @errorRegistre.
  ///
  /// In ca, this message translates to:
  /// **'Error desconegut en el registre.'**
  String get errorRegistre;

  /// No description provided for @crearCompte.
  ///
  /// In ca, this message translates to:
  /// **'Crear compte'**
  String get crearCompte;

  /// No description provided for @obtenirUbicacio.
  ///
  /// In ca, this message translates to:
  /// **'Obtenir la meva ubicació'**
  String get obtenirUbicacio;

  /// No description provided for @aplecNecessitaUbicacio.
  ///
  /// In ca, this message translates to:
  /// **'Aplec necessita conèixer la teva ubicació per mostrar-te els esdeveniments i informació rellevant prop teu.'**
  String get aplecNecessitaUbicacio;

  /// No description provided for @permetUbicacio.
  ///
  /// In ca, this message translates to:
  /// **'Permet la ubicació'**
  String get permetUbicacio;

  /// No description provided for @araNoe.
  ///
  /// In ca, this message translates to:
  /// **'Ara no'**
  String get araNoe;

  /// No description provided for @recomanatsPerATu.
  ///
  /// In ca, this message translates to:
  /// **'Recomanats per a tu'**
  String get recomanatsPerATu;

  /// No description provided for @aviatDisponible.
  ///
  /// In ca, this message translates to:
  /// **'Aviat disponible'**
  String get aviatDisponible;

  /// No description provided for @recomanacionsPersonalitzades.
  ///
  /// In ca, this message translates to:
  /// **'Les recomanacions personalitzades arriben ben aviat.'**
  String get recomanacionsPersonalitzades;

  /// No description provided for @noCategoriesDisponibles.
  ///
  /// In ca, this message translates to:
  /// **'No hi ha categories disponibles'**
  String get noCategoriesDisponibles;

  /// No description provided for @noPodenCarregarDetalls.
  ///
  /// In ca, this message translates to:
  /// **'No s\'han pogut carregar els detalls d\'aquest esdeveniment'**
  String get noPodenCarregarDetalls;

  /// No description provided for @noEventsTrobats.
  ///
  /// In ca, this message translates to:
  /// **'No s\'han trobat esdeveniments'**
  String get noEventsTrobats;

  /// No description provided for @crearEsdeveniment.
  ///
  /// In ca, this message translates to:
  /// **'Crear esdeveniment'**
  String get crearEsdeveniment;

  /// No description provided for @cercaHintText.
  ///
  /// In ca, this message translates to:
  /// **'Cerca esdeveniments, artistes...'**
  String get cercaHintText;

  /// No description provided for @gustosCulturals.
  ///
  /// In ca, this message translates to:
  /// **'Els teus gustos culturals'**
  String get gustosCulturals;

  /// No description provided for @seleccionaInteressos.
  ///
  /// In ca, this message translates to:
  /// **'Selecciona el que més t\'interessa per millorar les teves recomanacions.'**
  String get seleccionaInteressos;

  /// No description provided for @sinNom.
  ///
  /// In ca, this message translates to:
  /// **'Sense nom'**
  String get sinNom;

  /// No description provided for @ometre.
  ///
  /// In ca, this message translates to:
  /// **'Ometre'**
  String get ometre;

  /// No description provided for @desa.
  ///
  /// In ca, this message translates to:
  /// **'Desa'**
  String get desa;

  /// No description provided for @gustosDesats.
  ///
  /// In ca, this message translates to:
  /// **'Gustos desats correctament.'**
  String get gustosDesats;

  /// No description provided for @noPodenDesarGustos.
  ///
  /// In ca, this message translates to:
  /// **'No s\'han pogut desar els gustos.'**
  String get noPodenDesarGustos;

  /// No description provided for @misListes.
  ///
  /// In ca, this message translates to:
  /// **'Les meves llistes'**
  String get misListes;

  /// No description provided for @guardats.
  ///
  /// In ca, this message translates to:
  /// **'Guardats'**
  String get guardats;

  /// No description provided for @proxims.
  ///
  /// In ca, this message translates to:
  /// **'Pròxims'**
  String get proxims;

  /// No description provided for @historial.
  ///
  /// In ca, this message translates to:
  /// **'Historial'**
  String get historial;

  /// No description provided for @creador.
  ///
  /// In ca, this message translates to:
  /// **'Creador'**
  String get creador;

  /// No description provided for @elsmeusEsdeveniments.
  ///
  /// In ca, this message translates to:
  /// **'Els meus esdeveniments'**
  String get elsmeusEsdeveniments;

  /// No description provided for @escanerQR.
  ///
  /// In ca, this message translates to:
  /// **'Escàner QR'**
  String get escanerQR;

  /// No description provided for @ajustos.
  ///
  /// In ca, this message translates to:
  /// **'Ajustos'**
  String get ajustos;

  /// No description provided for @editarPerfil.
  ///
  /// In ca, this message translates to:
  /// **'Editar perfil'**
  String get editarPerfil;

  /// No description provided for @notificacions.
  ///
  /// In ca, this message translates to:
  /// **'Notificacions'**
  String get notificacions;

  /// No description provided for @idioma.
  ///
  /// In ca, this message translates to:
  /// **'Idioma'**
  String get idioma;

  /// No description provided for @ajudaSuport.
  ///
  /// In ca, this message translates to:
  /// **'Ajuda i suport'**
  String get ajudaSuport;

  /// No description provided for @tancaSessio.
  ///
  /// In ca, this message translates to:
  /// **'Tancar sessió'**
  String get tancaSessio;

  /// No description provided for @proxImament.
  ///
  /// In ca, this message translates to:
  /// **'Pròximament'**
  String get proxImament;

  /// No description provided for @nomDUsuariPerfil.
  ///
  /// In ca, this message translates to:
  /// **'Nom d\'usuari'**
  String get nomDUsuariPerfil;

  /// No description provided for @desaCanvis.
  ///
  /// In ca, this message translates to:
  /// **'Desa els canvis'**
  String get desaCanvis;

  /// No description provided for @nomUsuariNoPotEstarBuit.
  ///
  /// In ca, this message translates to:
  /// **'El nom d\'usuari no pot estar buit.'**
  String get nomUsuariNoPotEstarBuit;

  /// No description provided for @minim3CaractersPerfil.
  ///
  /// In ca, this message translates to:
  /// **'Mínim 3 caràcters.'**
  String get minim3CaractersPerfil;

  /// No description provided for @nomesLletresXifresGuioBaixPerfil.
  ///
  /// In ca, this message translates to:
  /// **'Només lletres, xifres i guió baix (_).'**
  String get nomesLletresXifresGuioBaixPerfil;

  /// No description provided for @nomUsuariJaEnUsPerfil.
  ///
  /// In ca, this message translates to:
  /// **'Aquest nom d\'usuari ja s\'utilitza.'**
  String get nomUsuariJaEnUsPerfil;

  /// No description provided for @errorDesarCanvis.
  ///
  /// In ca, this message translates to:
  /// **'Error en desar els canvis.'**
  String get errorDesarCanvis;

  /// No description provided for @perfilActualitzat.
  ///
  /// In ca, this message translates to:
  /// **'Perfil actualitzat correctament.'**
  String get perfilActualitzat;

  /// No description provided for @usuari.
  ///
  /// In ca, this message translates to:
  /// **'Usuari'**
  String get usuari;

  /// No description provided for @descobrir.
  ///
  /// In ca, this message translates to:
  /// **'Descobrir'**
  String get descobrir;

  /// No description provided for @mesDetalls.
  ///
  /// In ca, this message translates to:
  /// **'Més detalls'**
  String get mesDetalls;

  /// No description provided for @descarta.
  ///
  /// In ca, this message translates to:
  /// **'Descarta'**
  String get descarta;

  /// No description provided for @magrada.
  ///
  /// In ca, this message translates to:
  /// **'M\'agrada'**
  String get magrada;

  /// No description provided for @noMagrada.
  ///
  /// In ca, this message translates to:
  /// **'No m\'agrada'**
  String get noMagrada;

  /// No description provided for @informacioEvent.
  ///
  /// In ca, this message translates to:
  /// **'Informació de l\'event'**
  String get informacioEvent;

  /// No description provided for @gratuit.
  ///
  /// In ca, this message translates to:
  /// **'Gratuït'**
  String get gratuit;

  /// No description provided for @noHiHaEsdeveniments.
  ///
  /// In ca, this message translates to:
  /// **'No hi ha més esdeveniments per ara'**
  String get noHiHaEsdeveniments;

  /// No description provided for @tornaMesTard.
  ///
  /// In ca, this message translates to:
  /// **'Torna més tard per descobrir nous esdeveniments'**
  String get tornaMesTard;

  /// No description provided for @actualitzar.
  ///
  /// In ca, this message translates to:
  /// **'Actualitzar'**
  String get actualitzar;

  /// No description provided for @noHanPogutCarregar.
  ///
  /// In ca, this message translates to:
  /// **'No s\'han pogut carregar els esdeveniments'**
  String get noHanPogutCarregar;

  /// No description provided for @comproxaConnexio.
  ///
  /// In ca, this message translates to:
  /// **'Comprova la connexió i torna-ho a intentar'**
  String get comproxaConnexio;

  /// No description provided for @reintenta.
  ///
  /// In ca, this message translates to:
  /// **'Reintenta'**
  String get reintenta;

  /// No description provided for @detallEvent.
  ///
  /// In ca, this message translates to:
  /// **'Detall de l\'event'**
  String get detallEvent;

  /// No description provided for @seleccionaIdioma.
  ///
  /// In ca, this message translates to:
  /// **'Selecciona l\'idioma'**
  String get seleccionaIdioma;

  /// No description provided for @catala.
  ///
  /// In ca, this message translates to:
  /// **'Català'**
  String get catala;

  /// No description provided for @castella.
  ///
  /// In ca, this message translates to:
  /// **'Castellà'**
  String get castella;

  /// No description provided for @angles.
  ///
  /// In ca, this message translates to:
  /// **'Anglès'**
  String get angles;

  /// No description provided for @dataInici.
  ///
  /// In ca, this message translates to:
  /// **'Data d\'inici'**
  String get dataInici;

  /// No description provided for @ubicacioLabel.
  ///
  /// In ca, this message translates to:
  /// **'Ubicació'**
  String get ubicacioLabel;

  /// No description provided for @categoriaLabel.
  ///
  /// In ca, this message translates to:
  /// **'Categoria'**
  String get categoriaLabel;

  /// No description provided for @preuLabel.
  ///
  /// In ca, this message translates to:
  /// **'Preu'**
  String get preuLabel;

  /// No description provided for @solicitarUnirse.
  ///
  /// In ca, this message translates to:
  /// **'Sol·licitar unir-se'**
  String get solicitarUnirse;

  /// No description provided for @reservarEntrades.
  ///
  /// In ca, this message translates to:
  /// **'Reservar / Entrades'**
  String get reservarEntrades;

  /// No description provided for @noWebAssociada.
  ///
  /// In ca, this message translates to:
  /// **'Aquest esdeveniment no té cap web associada.'**
  String get noWebAssociada;

  /// No description provided for @assistire.
  ///
  /// In ca, this message translates to:
  /// **'Apuntar-me'**
  String get assistire;

  /// No description provided for @yaAsistiras.
  ///
  /// In ca, this message translates to:
  /// **'Ja estàs apuntat a aquest esdeveniment'**
  String get yaAsistiras;

  /// No description provided for @chatDelEsdeveniment.
  ///
  /// In ca, this message translates to:
  /// **'Xat de l\'esdeveniment'**
  String get chatDelEsdeveniment;

  /// No description provided for @guardarEsdeveniment.
  ///
  /// In ca, this message translates to:
  /// **'Guardar'**
  String get guardarEsdeveniment;

  /// No description provided for @desguardarEsdeveniment.
  ///
  /// In ca, this message translates to:
  /// **'Eliminar dels guardats'**
  String get desguardarEsdeveniment;

  /// No description provided for @solicitudEnviadaCorrectament.
  ///
  /// In ca, this message translates to:
  /// **'Sol·licitud enviada correctament'**
  String get solicitudEnviadaCorrectament;

  /// No description provided for @guardarAGoogleCalendar.
  ///
  /// In ca, this message translates to:
  /// **'Guardar al Google Calendar?'**
  String get guardarAGoogleCalendar;

  /// No description provided for @volsAfegirEsdeveniment.
  ///
  /// In ca, this message translates to:
  /// **'Vols que t\'afegim aquest esdeveniment al teu Google Calendar perquè no te\'l perdis?'**
  String get volsAfegirEsdeveniment;

  /// No description provided for @noGracies.
  ///
  /// In ca, this message translates to:
  /// **'No, gràcies'**
  String get noGracies;

  /// No description provided for @siAfegir.
  ///
  /// In ca, this message translates to:
  /// **'Sí, afegir'**
  String get siAfegir;

  /// No description provided for @afegitAlCalendari.
  ///
  /// In ca, this message translates to:
  /// **'Afegit al calendari'**
  String get afegitAlCalendari;

  /// No description provided for @noPodenObrirAutenticacio.
  ///
  /// In ca, this message translates to:
  /// **'No s\'ha pogut obrir la pàgina d\'autenticació'**
  String get noPodenObrirAutenticacio;

  /// No description provided for @noHiHaMissatges.
  ///
  /// In ca, this message translates to:
  /// **'No hi ha missatges encara'**
  String get noHiHaMissatges;

  /// No description provided for @siguiElPrimerASaludar.
  ///
  /// In ca, this message translates to:
  /// **'Sigues el primer en saludar!'**
  String get siguiElPrimerASaludar;

  /// No description provided for @accessRestringit.
  ///
  /// In ca, this message translates to:
  /// **'Accés restringit'**
  String get accessRestringit;

  /// No description provided for @tornarAlEsdeveniment.
  ///
  /// In ca, this message translates to:
  /// **'Tornar a l\'esdeveniment'**
  String get tornarAlEsdeveniment;

  /// No description provided for @escriuUnMissatge.
  ///
  /// In ca, this message translates to:
  /// **'Escriu un missatge...'**
  String get escriuUnMissatge;

  /// No description provided for @reportarMissatgeOpcio.
  ///
  /// In ca, this message translates to:
  /// **'Reportar missatge'**
  String get reportarMissatgeOpcio;

  /// No description provided for @eliminarMissatgeOpcio.
  ///
  /// In ca, this message translates to:
  /// **'Eliminar missatge'**
  String get eliminarMissatgeOpcio;

  /// No description provided for @perQueReportar.
  ///
  /// In ca, this message translates to:
  /// **'Per què vols reportar aquest missatge?'**
  String get perQueReportar;

  /// No description provided for @ofensiu.
  ///
  /// In ca, this message translates to:
  /// **'Ofensiu'**
  String get ofensiu;

  /// No description provided for @assetjament.
  ///
  /// In ca, this message translates to:
  /// **'Assetjament'**
  String get assetjament;

  /// No description provided for @inapropiat.
  ///
  /// In ca, this message translates to:
  /// **'Inapropiat'**
  String get inapropiat;

  /// No description provided for @altreOpcio.
  ///
  /// In ca, this message translates to:
  /// **'Altre'**
  String get altreOpcio;

  /// No description provided for @rao.
  ///
  /// In ca, this message translates to:
  /// **'Raó'**
  String get rao;

  /// No description provided for @cancelar.
  ///
  /// In ca, this message translates to:
  /// **'Cancel·lar'**
  String get cancelar;

  /// No description provided for @reportar.
  ///
  /// In ca, this message translates to:
  /// **'Reportar'**
  String get reportar;

  /// No description provided for @estasSegurEliminar.
  ///
  /// In ca, this message translates to:
  /// **'Estàs segur que vols eliminar aquest missatge?'**
  String get estasSegurEliminar;

  /// No description provided for @eliminar.
  ///
  /// In ca, this message translates to:
  /// **'Eliminar'**
  String get eliminar;

  /// No description provided for @missatgeReportat.
  ///
  /// In ca, this message translates to:
  /// **'Missatge reportat'**
  String get missatgeReportat;

  /// No description provided for @estaEscrivint.
  ///
  /// In ca, this message translates to:
  /// **'està escrivint...'**
  String get estaEscrivint;

  /// No description provided for @estanEscrivint.
  ///
  /// In ca, this message translates to:
  /// **'estan escrivint...'**
  String get estanEscrivint;

  /// No description provided for @missatgeEliminat.
  ///
  /// In ca, this message translates to:
  /// **'[Missatge eliminat]'**
  String get missatgeEliminat;

  /// No description provided for @reconnecting.
  ///
  /// In ca, this message translates to:
  /// **'Reconnectant...'**
  String get reconnecting;

  /// No description provided for @connectionLost.
  ///
  /// In ca, this message translates to:
  /// **'Connexió perduda'**
  String get connectionLost;

  /// No description provided for @proximsEsdeveniments.
  ///
  /// In ca, this message translates to:
  /// **'Pròxims esdeveniments'**
  String get proximsEsdeveniments;

  /// No description provided for @noTensEsdevenimentsProxims.
  ///
  /// In ca, this message translates to:
  /// **'No tens esdeveniments pròxims'**
  String get noTensEsdevenimentsProxims;

  /// No description provided for @registraTePerVeureLsAqui.
  ///
  /// In ca, this message translates to:
  /// **'Registra\'t en esdeveniments per veure\'ls aquí'**
  String get registraTePerVeureLsAqui;

  /// No description provided for @registratBadge.
  ///
  /// In ca, this message translates to:
  /// **'Registrat'**
  String get registratBadge;

  /// No description provided for @historialDEsdeveniments.
  ///
  /// In ca, this message translates to:
  /// **'Historial d\'esdeveniments'**
  String get historialDEsdeveniments;

  /// No description provided for @encaraNoTensHistorial.
  ///
  /// In ca, this message translates to:
  /// **'Encara no tens esdeveniments al teu historial'**
  String get encaraNoTensHistorial;

  /// No description provided for @finalitzat.
  ///
  /// In ca, this message translates to:
  /// **'Finalitzat'**
  String get finalitzat;

  /// No description provided for @encaraNoHasCriat.
  ///
  /// In ca, this message translates to:
  /// **'Encara no has creat esdeveniments.'**
  String get encaraNoHasCriat;

  /// No description provided for @privat.
  ///
  /// In ca, this message translates to:
  /// **'Privat'**
  String get privat;

  /// No description provided for @publicLabel.
  ///
  /// In ca, this message translates to:
  /// **'Públic'**
  String get publicLabel;

  /// No description provided for @iniciColon.
  ///
  /// In ca, this message translates to:
  /// **'Inici:'**
  String get iniciColon;

  /// No description provided for @fiColon.
  ///
  /// In ca, this message translates to:
  /// **'Fi:'**
  String get fiColon;

  /// No description provided for @maxParticipantsColon.
  ///
  /// In ca, this message translates to:
  /// **'Màx. participants:'**
  String get maxParticipantsColon;

  /// No description provided for @editar.
  ///
  /// In ca, this message translates to:
  /// **'Editar'**
  String get editar;

  /// No description provided for @solicituds.
  ///
  /// In ca, this message translates to:
  /// **'Sol·licituds'**
  String get solicituds;

  /// No description provided for @gestioSolicituds.
  ///
  /// In ca, this message translates to:
  /// **'Gestió de sol·licituds'**
  String get gestioSolicituds;

  /// No description provided for @solicitudAcceptada.
  ///
  /// In ca, this message translates to:
  /// **'Sol·licitud acceptada.'**
  String get solicitudAcceptada;

  /// No description provided for @solicitudRebutjada.
  ///
  /// In ca, this message translates to:
  /// **'Sol·licitud rebutjada.'**
  String get solicitudRebutjada;

  /// No description provided for @noPodenRespondreSolicitud.
  ///
  /// In ca, this message translates to:
  /// **'No s\'ha pogut respondre.'**
  String get noPodenRespondreSolicitud;

  /// No description provided for @noHiHaSolicitudsPendents.
  ///
  /// In ca, this message translates to:
  /// **'No hi ha sol·licituds pendents per a {titol}.'**
  String noHiHaSolicitudsPendents(String titol);

  /// No description provided for @usuariNum.
  ///
  /// In ca, this message translates to:
  /// **'Usuari #{num}'**
  String usuariNum(int num);

  /// No description provided for @solicitudNum.
  ///
  /// In ca, this message translates to:
  /// **'Sol·licitud #{num}'**
  String solicitudNum(int num);

  /// No description provided for @rebutjar.
  ///
  /// In ca, this message translates to:
  /// **'Rebutjar'**
  String get rebutjar;

  /// No description provided for @acceptar.
  ///
  /// In ca, this message translates to:
  /// **'Acceptar'**
  String get acceptar;

  /// No description provided for @crearEsdevenimentPrivat.
  ///
  /// In ca, this message translates to:
  /// **'Crear esdeveniment privat'**
  String get crearEsdevenimentPrivat;

  /// No description provided for @titolObligatori.
  ///
  /// In ca, this message translates to:
  /// **'El títol és obligatori.'**
  String get titolObligatori;

  /// No description provided for @latLonNumeriques.
  ///
  /// In ca, this message translates to:
  /// **'Latitud i longitud han de ser numèriques.'**
  String get latLonNumeriques;

  /// No description provided for @maxParticipantsMajorQue0.
  ///
  /// In ca, this message translates to:
  /// **'El màx. participants ha de ser major que 0.'**
  String get maxParticipantsMajorQue0;

  /// No description provided for @esdevenimentPrivatCreat.
  ///
  /// In ca, this message translates to:
  /// **'Esdeveniment privat creat correctament.'**
  String get esdevenimentPrivatCreat;

  /// No description provided for @errorCrearEsdeveniment.
  ///
  /// In ca, this message translates to:
  /// **'Error en crear l\'esdeveniment.'**
  String get errorCrearEsdeveniment;

  /// No description provided for @errorConnexioServidor.
  ///
  /// In ca, this message translates to:
  /// **'Error de connexió amb el servidor.'**
  String get errorConnexioServidor;

  /// No description provided for @titolLabel.
  ///
  /// In ca, this message translates to:
  /// **'Títol *'**
  String get titolLabel;

  /// No description provided for @descripcioLabel.
  ///
  /// In ca, this message translates to:
  /// **'Descripció'**
  String get descripcioLabel;

  /// No description provided for @fiOpcional.
  ///
  /// In ca, this message translates to:
  /// **'Fi (opcional)'**
  String get fiOpcional;

  /// No description provided for @latitudLabel.
  ///
  /// In ca, this message translates to:
  /// **'Latitud *'**
  String get latitudLabel;

  /// No description provided for @longitudLabel.
  ///
  /// In ca, this message translates to:
  /// **'Longitud *'**
  String get longitudLabel;

  /// No description provided for @maxParticipantsLabel.
  ///
  /// In ca, this message translates to:
  /// **'Màx. participants'**
  String get maxParticipantsLabel;

  /// No description provided for @creant.
  ///
  /// In ca, this message translates to:
  /// **'Creant...'**
  String get creant;

  /// No description provided for @editarEsdeveniment.
  ///
  /// In ca, this message translates to:
  /// **'Editar esdeveniment'**
  String get editarEsdeveniment;

  /// No description provided for @esdevenimentActualitzat.
  ///
  /// In ca, this message translates to:
  /// **'Esdeveniment actualitzat correctament.'**
  String get esdevenimentActualitzat;

  /// No description provided for @noPodenActualitzar.
  ///
  /// In ca, this message translates to:
  /// **'No s\'ha pogut actualitzar.'**
  String get noPodenActualitzar;

  /// No description provided for @desant.
  ///
  /// In ca, this message translates to:
  /// **'Desant...'**
  String get desant;

  /// No description provided for @encaNoTensGuardats.
  ///
  /// In ca, this message translates to:
  /// **'Encara no tens esdeveniments guardats'**
  String get encaNoTensGuardats;

  /// No description provided for @guardatsSubtitol.
  ///
  /// In ca, this message translates to:
  /// **'Els esdeveniments que guardis apareixeran aquí'**
  String get guardatsSubtitol;

  /// No description provided for @eliminarEsdeveniment.
  ///
  /// In ca, this message translates to:
  /// **'Eliminar esdeveniment'**
  String get eliminarEsdeveniment;

  /// No description provided for @volsEliminarGuardat.
  ///
  /// In ca, this message translates to:
  /// **'Vols eliminar aquest esdeveniment dels teus guardats?'**
  String get volsEliminarGuardat;

  /// No description provided for @albumCultural.
  ///
  /// In ca, this message translates to:
  /// **'Àlbum Cultural'**
  String get albumCultural;

  /// No description provided for @descobreixCatalunyaComarques.
  ///
  /// In ca, this message translates to:
  /// **'Descobreix Catalunya comarca a comarca'**
  String get descobreixCatalunyaComarques;

  /// No description provided for @lliscaColleccions.
  ///
  /// In ca, this message translates to:
  /// **'Llisca per veure les col·leccions'**
  String get lliscaColleccions;

  /// No description provided for @lliscaInsignies.
  ///
  /// In ca, this message translates to:
  /// **'Llisca per veure les insígnies'**
  String get lliscaInsignies;

  /// No description provided for @lliscaCategoria.
  ///
  /// In ca, this message translates to:
  /// **'Llisca per canviar de categoria'**
  String get lliscaCategoria;

  /// No description provided for @obreAlbumComarca.
  ///
  /// In ca, this message translates to:
  /// **'Obre l\'àlbum cultural de {comarca}?'**
  String obreAlbumComarca(String comarca);

  /// No description provided for @cancella.
  ///
  /// In ca, this message translates to:
  /// **'Cancel·la'**
  String get cancella;

  /// No description provided for @obre.
  ///
  /// In ca, this message translates to:
  /// **'Obre'**
  String get obre;

  /// No description provided for @trobat.
  ///
  /// In ca, this message translates to:
  /// **'TROBAT'**
  String get trobat;

  /// No description provided for @filtres.
  ///
  /// In ca, this message translates to:
  /// **'Filtres'**
  String get filtres;

  /// No description provided for @netejaFiltres.
  ///
  /// In ca, this message translates to:
  /// **'Neteja tot'**
  String get netejaFiltres;

  /// No description provided for @aplicaFiltres.
  ///
  /// In ca, this message translates to:
  /// **'Aplica els filtres'**
  String get aplicaFiltres;

  /// No description provided for @seleccionaUbicacio.
  ///
  /// In ca, this message translates to:
  /// **'Selecciona una ubicació'**
  String get seleccionaUbicacio;

  /// No description provided for @data.
  ///
  /// In ca, this message translates to:
  /// **'Data'**
  String get data;

  /// No description provided for @dePagament.
  ///
  /// In ca, this message translates to:
  /// **'De pagament'**
  String get dePagament;

  /// No description provided for @iniciData.
  ///
  /// In ca, this message translates to:
  /// **'Inici'**
  String get iniciData;

  /// No description provided for @finalData.
  ///
  /// In ca, this message translates to:
  /// **'Final'**
  String get finalData;

  /// No description provided for @maxAbreviatura.
  ///
  /// In ca, this message translates to:
  /// **'Màx.'**
  String get maxAbreviatura;

  /// No description provided for @comarcaBlocada.
  ///
  /// In ca, this message translates to:
  /// **'{comarca} encara no s\'ha desbloquejat'**
  String comarcaBlocada(String comarca);

  /// No description provided for @direccioLabel.
  ///
  /// In ca, this message translates to:
  /// **'Adreça *'**
  String get direccioLabel;

  /// No description provided for @municipiLabel.
  ///
  /// In ca, this message translates to:
  /// **'Municipi *'**
  String get municipiLabel;

  /// No description provided for @codiPostalLabel.
  ///
  /// In ca, this message translates to:
  /// **'Codi postal *'**
  String get codiPostalLabel;

  /// No description provided for @provinciaLabel.
  ///
  /// In ca, this message translates to:
  /// **'Província *'**
  String get provinciaLabel;

  /// No description provided for @afegirFoto.
  ///
  /// In ca, this message translates to:
  /// **'Afegir foto'**
  String get afegirFoto;

  /// No description provided for @canviarFoto.
  ///
  /// In ca, this message translates to:
  /// **'Canviar foto'**
  String get canviarFoto;

  /// No description provided for @titolNoEmojis.
  ///
  /// In ca, this message translates to:
  /// **'El títol no pot contenir emojis'**
  String get titolNoEmojis;

  /// No description provided for @direccioObligatoria.
  ///
  /// In ca, this message translates to:
  /// **'L\'adreça és obligatòria'**
  String get direccioObligatoria;

  /// No description provided for @municipiObligatori.
  ///
  /// In ca, this message translates to:
  /// **'El municipi és obligatori'**
  String get municipiObligatori;

  /// No description provided for @codiPostalObligatori.
  ///
  /// In ca, this message translates to:
  /// **'El codi postal és obligatori'**
  String get codiPostalObligatori;

  /// No description provided for @provinciaObligatoria.
  ///
  /// In ca, this message translates to:
  /// **'La província és obligatòria'**
  String get provinciaObligatoria;

  /// No description provided for @confirmarEliminarEsdeveniment.
  ///
  /// In ca, this message translates to:
  /// **'Eliminar esdeveniment'**
  String get confirmarEliminarEsdeveniment;

  /// No description provided for @confirmarEliminarEsdevenimentMissatge.
  ///
  /// In ca, this message translates to:
  /// **'Estàs segur que vols eliminar aquest esdeveniment privat? Aquesta acció no es pot desfer.'**
  String get confirmarEliminarEsdevenimentMissatge;

  /// No description provided for @esdevenimentEliminat.
  ///
  /// In ca, this message translates to:
  /// **'Esdeveniment eliminat correctament'**
  String get esdevenimentEliminat;

  /// No description provided for @eliminant.
  ///
  /// In ca, this message translates to:
  /// **'Eliminant...'**
  String get eliminant;

  /// No description provided for @cancelarInscripcio.
  ///
  /// In ca, this message translates to:
  /// **'Cancel·lar inscripció'**
  String get cancelarInscripcio;

  /// No description provided for @cancelarInscripcioMissatge.
  ///
  /// In ca, this message translates to:
  /// **'Segur que vols desapuntar-te d\'aquest esdeveniment?'**
  String get cancelarInscripcioMissatge;

  /// No description provided for @confirmar.
  ///
  /// In ca, this message translates to:
  /// **'Confirmar'**
  String get confirmar;

  /// No description provided for @errorCancellarInscripcio.
  ///
  /// In ca, this message translates to:
  /// **'No s\'ha pogut cancel·lar la inscripció.'**
  String get errorCancellarInscripcio;

  /// No description provided for @inscripcioCancelada.
  ///
  /// In ca, this message translates to:
  /// **'Inscripció cancel·lada correctament'**
  String get inscripcioCancelada;

  /// No description provided for @solicitudEnviadaAmbNotificacio.
  ///
  /// In ca, this message translates to:
  /// **'T\'avisarem quan l\'organitzador respongui. Si t\'accepten, ho veuràs a Pròxims.'**
  String get solicitudEnviadaAmbNotificacio;

  /// No description provided for @participants.
  ///
  /// In ca, this message translates to:
  /// **'Participants'**
  String get participants;

  /// No description provided for @tots.
  ///
  /// In ca, this message translates to:
  /// **'Tots'**
  String get tots;

  /// No description provided for @acceptats.
  ///
  /// In ca, this message translates to:
  /// **'Acceptats'**
  String get acceptats;

  /// No description provided for @pendents.
  ///
  /// In ca, this message translates to:
  /// **'Pendents'**
  String get pendents;

  /// No description provided for @rebutjats.
  ///
  /// In ca, this message translates to:
  /// **'Rebutjats'**
  String get rebutjats;

  /// No description provided for @noHiHaParticipants.
  ///
  /// In ca, this message translates to:
  /// **'No hi ha participants en aquest filtre'**
  String get noHiHaParticipants;

  /// No description provided for @escanejar.
  ///
  /// In ca, this message translates to:
  /// **'Escanejar'**
  String get escanejar;

  /// No description provided for @mostrarEntrada.
  ///
  /// In ca, this message translates to:
  /// **'Mostrar entrada'**
  String get mostrarEntrada;

  /// No description provided for @entradaValida.
  ///
  /// In ca, this message translates to:
  /// **'Entrada vàlida'**
  String get entradaValida;

  /// No description provided for @entradaJaEscanejada.
  ///
  /// In ca, this message translates to:
  /// **'Ja escanejada'**
  String get entradaJaEscanejada;

  /// No description provided for @entradaInvalida.
  ///
  /// In ca, this message translates to:
  /// **'Entrada invàlida'**
  String get entradaInvalida;

  /// No description provided for @continuar.
  ///
  /// In ca, this message translates to:
  /// **'Continuar'**
  String get continuar;

  /// No description provided for @escanejarEntrades.
  ///
  /// In ca, this message translates to:
  /// **'Escanejar entrades'**
  String get escanejarEntrades;

  /// No description provided for @esperantCodiQR.
  ///
  /// In ca, this message translates to:
  /// **'Esperant codi QR...'**
  String get esperantCodiQR;

  /// No description provided for @solicitudAcceptadaNotificacio.
  ///
  /// In ca, this message translates to:
  /// **'Has estat acceptat/da a {eventTitle}. Ja pots veure la teva entrada a Pròxims.'**
  String solicitudAcceptadaNotificacio(String eventTitle);

  /// No description provided for @solicitudRebutjadaNotificacio.
  ///
  /// In ca, this message translates to:
  /// **'La teva sol·licitud per a {eventTitle} no ha estat acceptada.'**
  String solicitudRebutjadaNotificacio(String eventTitle);

  /// No description provided for @noHiHaNotificacions.
  ///
  /// In ca, this message translates to:
  /// **'No tens notificacions'**
  String get noHiHaNotificacions;

  /// No description provided for @marcadaComLlegida.
  ///
  /// In ca, this message translates to:
  /// **'Marcada com a llegida'**
  String get marcadaComLlegida;

  /// No description provided for @ubicacioEsdeveniment.
  ///
  /// In ca, this message translates to:
  /// **'Ubicació de l\'esdeveniment'**
  String get ubicacioEsdeveniment;

  /// No description provided for @tocaElMapa.
  ///
  /// In ca, this message translates to:
  /// **'Pots tocar el mapa per ajustar la ubicació exacta.'**
  String get tocaElMapa;

  /// No description provided for @entradaValidada.
  ///
  /// In ca, this message translates to:
  /// **'Entrada validada ✓'**
  String get entradaValidada;

  /// No description provided for @apuntaAlCodiQR.
  ///
  /// In ca, this message translates to:
  /// **'Apunta al codi QR'**
  String get apuntaAlCodiQR;

  /// No description provided for @codiEsdeveniment.
  ///
  /// In ca, this message translates to:
  /// **'Codi de l\'esdeveniment'**
  String get codiEsdeveniment;

  /// No description provided for @unirsPerCodi.
  ///
  /// In ca, this message translates to:
  /// **'Unir-se per codi'**
  String get unirsPerCodi;

  /// No description provided for @cercaEsdevenimentPrivat.
  ///
  /// In ca, this message translates to:
  /// **'Cerca esdeveniment privat'**
  String get cercaEsdevenimentPrivat;

  /// No description provided for @buscar.
  ///
  /// In ca, this message translates to:
  /// **'Buscar'**
  String get buscar;

  /// No description provided for @configuracioNotificacions.
  ///
  /// In ca, this message translates to:
  /// **'Configuració de notificacions'**
  String get configuracioNotificacions;

  /// No description provided for @solicitudsAcceso.
  ///
  /// In ca, this message translates to:
  /// **'Sol·licituds d\'accés'**
  String get solicitudsAcceso;

  /// No description provided for @recordatoris.
  ///
  /// In ca, this message translates to:
  /// **'Recordatoris'**
  String get recordatoris;

  /// No description provided for @decisions.
  ///
  /// In ca, this message translates to:
  /// **'Decisions'**
  String get decisions;

  /// No description provided for @missatgesChat.
  ///
  /// In ca, this message translates to:
  /// **'Missatges de xat'**
  String get missatgesChat;

  /// No description provided for @alertesInactivitat.
  ///
  /// In ca, this message translates to:
  /// **'Alertes d\'inactivitat'**
  String get alertesInactivitat;

  /// No description provided for @sinNotificaciones.
  ///
  /// In ca, this message translates to:
  /// **'Sense notificacions'**
  String get sinNotificaciones;

  /// No description provided for @aquiApareixeranNotificacions.
  ///
  /// In ca, this message translates to:
  /// **'Aquí apareixeran les teves notificacions.'**
  String get aquiApareixeranNotificacions;

  /// No description provided for @araMateix.
  ///
  /// In ca, this message translates to:
  /// **'Ara mateix'**
  String get araMateix;

  /// No description provided for @faMinuts.
  ///
  /// In ca, this message translates to:
  /// **'Fa {min} min'**
  String faMinuts(int min);

  /// No description provided for @faHores.
  ///
  /// In ca, this message translates to:
  /// **'Fa {h} h'**
  String faHores(int h);

  /// No description provided for @faDies.
  ///
  /// In ca, this message translates to:
  /// **'Fa {d} dies'**
  String faDies(int d);

  /// No description provided for @buscarDireccio.
  ///
  /// In ca, this message translates to:
  /// **'Cerca adreça...'**
  String get buscarDireccio;

  /// No description provided for @seleccionaUnaDireccio.
  ///
  /// In ca, this message translates to:
  /// **'Selecciona una adreça de la llista.'**
  String get seleccionaUnaDireccio;

  /// No description provided for @esdevenimentsPrivats.
  ///
  /// In ca, this message translates to:
  /// **'Esdeveniments privats'**
  String get esdevenimentsPrivats;

  /// No description provided for @lesMevesEntrades.
  ///
  /// In ca, this message translates to:
  /// **'Les meves entrades'**
  String get lesMevesEntrades;

  /// No description provided for @veureLaEntrada.
  ///
  /// In ca, this message translates to:
  /// **'Veure entrada'**
  String get veureLaEntrada;

  /// No description provided for @noTensEntrades.
  ///
  /// In ca, this message translates to:
  /// **'No tens cap entrada privada pendent.'**
  String get noTensEntrades;

  /// No description provided for @gestionarElMeuEvent.
  ///
  /// In ca, this message translates to:
  /// **'Gestionar el meu esdeveniment'**
  String get gestionarElMeuEvent;

  /// No description provided for @compartirCodiAcces.
  ///
  /// In ca, this message translates to:
  /// **'Compartir codi d\'accés'**
  String get compartirCodiAcces;

  /// No description provided for @compartirCodiDescripcio.
  ///
  /// In ca, this message translates to:
  /// **'Comparteix aquest codi perquè altres usuaris puguin sol·licitar unir-se a l\'esdeveniment.'**
  String get compartirCodiDescripcio;

  /// No description provided for @codiCopiat.
  ///
  /// In ca, this message translates to:
  /// **'Codi copiat al porta-retalls'**
  String get codiCopiat;

  /// No description provided for @copiarCodi.
  ///
  /// In ca, this message translates to:
  /// **'Copiar codi'**
  String get copiarCodi;

  /// No description provided for @solicitudsPendents.
  ///
  /// In ca, this message translates to:
  /// **'{count, plural, =0{Cap sol·licitud pendent} one{1 sol·licitud pendent} other{{count} sol·licituds pendents}}'**
  String solicitudsPendents(int count);

  /// No description provided for @participantsAcceptats.
  ///
  /// In ca, this message translates to:
  /// **'{count, plural, =0{Cap participant} one{1 participant} other{{count} participants}}'**
  String participantsAcceptats(int count);

  /// No description provided for @seccioGeneral.
  ///
  /// In ca, this message translates to:
  /// **'General'**
  String get seccioGeneral;

  /// No description provided for @seccioUbicacio.
  ///
  /// In ca, this message translates to:
  /// **'Ubicació'**
  String get seccioUbicacio;

  /// No description provided for @seccioSeguretat.
  ///
  /// In ca, this message translates to:
  /// **'Seguretat'**
  String get seccioSeguretat;

  /// No description provided for @seccioInteressos.
  ///
  /// In ca, this message translates to:
  /// **'Interessos'**
  String get seccioInteressos;

  /// No description provided for @biografiaLabel.
  ///
  /// In ca, this message translates to:
  /// **'Biografia'**
  String get biografiaLabel;

  /// No description provided for @biografiaHint.
  ///
  /// In ca, this message translates to:
  /// **'Escriu alguna cosa sobre tu...'**
  String get biografiaHint;

  /// No description provided for @dataNaixementLabel.
  ///
  /// In ca, this message translates to:
  /// **'Data de naixement'**
  String get dataNaixementLabel;

  /// No description provided for @ubicacioPerfilLabel.
  ///
  /// In ca, this message translates to:
  /// **'Ubicació'**
  String get ubicacioPerfilLabel;

  /// No description provided for @contrasenyaActualLabel.
  ///
  /// In ca, this message translates to:
  /// **'Contrasenya actual'**
  String get contrasenyaActualLabel;

  /// No description provided for @novaContrasenyaLabel.
  ///
  /// In ca, this message translates to:
  /// **'Nova contrasenya'**
  String get novaContrasenyaLabel;

  /// No description provided for @confirmarNovaContrasenyaLabel.
  ///
  /// In ca, this message translates to:
  /// **'Confirmar nova contrasenya'**
  String get confirmarNovaContrasenyaLabel;

  /// No description provided for @descartarCanvisTitol.
  ///
  /// In ca, this message translates to:
  /// **'Descartar canvis?'**
  String get descartarCanvisTitol;

  /// No description provided for @descartarCanvisMissatge.
  ///
  /// In ca, this message translates to:
  /// **'Tens canvis sense desar. Segur que vols sortir?'**
  String get descartarCanvisMissatge;

  /// No description provided for @surt.
  ///
  /// In ca, this message translates to:
  /// **'Sortir'**
  String get surt;

  /// No description provided for @continuaEditant.
  ///
  /// In ca, this message translates to:
  /// **'Seguir editant'**
  String get continuaEditant;

  /// No description provided for @cercaAdrecaHint.
  ///
  /// In ca, this message translates to:
  /// **'Cerca una adreça...'**
  String get cercaAdrecaHint;

  /// No description provided for @toqueuMapaUbicacio.
  ///
  /// In ca, this message translates to:
  /// **'Toca el mapa per ajustar la ubicació exacta.'**
  String get toqueuMapaUbicacio;

  /// No description provided for @senseBio.
  ///
  /// In ca, this message translates to:
  /// **'Encara no té una bio.'**
  String get senseBio;

  /// No description provided for @albumTabInsignies.
  ///
  /// In ca, this message translates to:
  /// **'Insígnies'**
  String get albumTabInsignies;

  /// No description provided for @albumTabRankings.
  ///
  /// In ca, this message translates to:
  /// **'Rankings'**
  String get albumTabRankings;

  /// No description provided for @encaraNoInsignies.
  ///
  /// In ca, this message translates to:
  /// **'Encara no hi ha insígnies disponibles.'**
  String get encaraNoInsignies;

  /// No description provided for @insigniesEspecials.
  ///
  /// In ca, this message translates to:
  /// **'Especials'**
  String get insigniesEspecials;

  /// No description provided for @insigniesEspecDesc.
  ///
  /// In ca, this message translates to:
  /// **'Insígnies úniques d\'esdeveniments especials'**
  String get insigniesEspecDesc;

  /// No description provided for @badgesProgress.
  ///
  /// In ca, this message translates to:
  /// **'Has aconseguit {earned} de {total} insígnies'**
  String badgesProgress(int earned, int total);

  /// No description provided for @rankingGlobal.
  ///
  /// In ca, this message translates to:
  /// **'Global'**
  String get rankingGlobal;

  /// No description provided for @rankingCategoria.
  ///
  /// In ca, this message translates to:
  /// **'Categoria'**
  String get rankingCategoria;

  /// No description provided for @rankingComarca.
  ///
  /// In ca, this message translates to:
  /// **'Comarca'**
  String get rankingComarca;

  /// No description provided for @seleccionaCategoria.
  ///
  /// In ca, this message translates to:
  /// **'Selecciona una categoria'**
  String get seleccionaCategoria;

  /// No description provided for @seleccionaComarca.
  ///
  /// In ca, this message translates to:
  /// **'Selecciona una comarca'**
  String get seleccionaComarca;

  /// No description provided for @carregaMes.
  ///
  /// In ca, this message translates to:
  /// **'Carrega més'**
  String get carregaMes;

  /// No description provided for @senseDadesRanquing.
  ///
  /// In ca, this message translates to:
  /// **'Sense dades de rànquing'**
  String get senseDadesRanquing;

  /// No description provided for @scoreEsdeveniments.
  ///
  /// In ca, this message translates to:
  /// **'{score} esdeveniments'**
  String scoreEsdeveniments(int score);

  /// No description provided for @historialComarca.
  ///
  /// In ca, this message translates to:
  /// **'Historial de {comarca}'**
  String historialComarca(String comarca);

  /// No description provided for @validaAssistencia.
  ///
  /// In ca, this message translates to:
  /// **'Valida assistència'**
  String get validaAssistencia;

  /// No description provided for @assistenciaConfirmada.
  ///
  /// In ca, this message translates to:
  /// **'Assistència confirmada! 🎉'**
  String get assistenciaConfirmada;

  /// No description provided for @assistenciaJaValidada.
  ///
  /// In ca, this message translates to:
  /// **'Assistència validada ✓'**
  String get assistenciaJaValidada;

  /// No description provided for @bannerValidaAssistencia.
  ///
  /// In ca, this message translates to:
  /// **'Valida la teva assistència en arribar a l\'esdeveniment per aconseguir insígnies i pujar al rànquing.'**
  String get bannerValidaAssistencia;

  /// No description provided for @errorUbicacioPermis.
  ///
  /// In ca, this message translates to:
  /// **'Cal permís d\'ubicació per validar l\'assistència.'**
  String get errorUbicacioPermis;

  /// No description provided for @errorUbicacioPermisDefinitiu.
  ///
  /// In ca, this message translates to:
  /// **'Habilita la ubicació des de la configuració del dispositiu.'**
  String get errorUbicacioPermisDefinitiu;

  /// No description provided for @errorUbicacioTimeout.
  ///
  /// In ca, this message translates to:
  /// **'No s\'ha pogut obtenir la ubicació. Intenta-ho de nou.'**
  String get errorUbicacioTimeout;

  /// No description provided for @noHistorialComarca.
  ///
  /// In ca, this message translates to:
  /// **'Encara no has assistit a cap event de {comarca}.'**
  String noHistorialComarca(String comarca);

  /// No description provided for @filtrarPerComarca.
  ///
  /// In ca, this message translates to:
  /// **'Filtra per comarca'**
  String get filtrarPerComarca;

  /// No description provided for @totesLesComarques.
  ///
  /// In ca, this message translates to:
  /// **'Totes les comarques'**
  String get totesLesComarques;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['ca', 'en', 'es'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ca':
      return AppLocalizationsCa();
    case 'en':
      return AppLocalizationsEn();
    case 'es':
      return AppLocalizationsEs();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
