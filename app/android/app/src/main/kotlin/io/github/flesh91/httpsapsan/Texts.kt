package io.github.flesh91.httpsapsan

import android.content.Context
import java.util.Locale

/**
 * Strings shown by the Android side (notifications, picture-in-picture actions), in the language
 * chosen in the app, or for "system" the one the app picks from the phone's languages by the same
 * rule as _systemLanguage in lib/l10n.dart. Keep the codes in step with languageNames there.
 */
object Texts {
    private const val PREFS = "netsieve"

    /** The languages of the interface, as the codes the app keeps in Settings. */
    private val LANGUAGES = listOf("en", "uk", "es", "pt-BR", "de", "fr", "tr", "id", "pl", "ru")

    fun setLanguage(context: Context, code: String) {
        context.getSharedPreferences(PREFS, Context.MODE_PRIVATE).edit().putString("lang", code).apply()
    }

    /** The language of the texts: the saved one when it is a language of the app, else the system one. */
    internal fun language(context: Context): String {
        val code = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE).getString("lang", "system")
        if (code in LANGUAGES) return code!!
        val list = context.resources.configuration.locales
        return systemLanguage((0 until list.size()).map { list.get(it) })
    }

    /** For the phone's languages, in their order: the same language and region, else the same language, else English. */
    internal fun systemLanguage(phone: List<Locale>): String {
        for (l in phone) {
            // Java still names Indonesian "in"; the app (like dart:ui Locale) uses "id".
            val lang = if (l.language == "in") "id" else l.language
            val exact = if (l.country.isNullOrEmpty()) lang else "$lang-${l.country}"
            if (exact in LANGUAGES) return exact
            LANGUAGES.firstOrNull { it.substringBefore('-') == lang }?.let { return it }
        }
        return "en"
    }

    private fun pick(c: Context, texts: Map<String, String>): String = texts[language(c)] ?: texts.getValue("en")

    private val CAPTURING = mapOf(
        "en" to "HttpSapsan is capturing traffic",
        "uk" to "HttpSapsan перехоплює трафік",
        "es" to "HttpSapsan está capturando el tráfico",
        "pt-BR" to "O HttpSapsan está capturando o tráfego",
        "de" to "HttpSapsan zeichnet den Datenverkehr auf",
        "fr" to "HttpSapsan capture le trafic",
        "tr" to "HttpSapsan trafiği yakalıyor",
        "id" to "HttpSapsan sedang menangkap lalu lintas",
        "pl" to "HttpSapsan przechwytuje ruch",
        "ru" to "HttpSapsan перехватывает трафик",
    )
    private val CAPTURING_HINT = mapOf(
        "en" to "Tap to open, or stop from here",
        "uk" to "Торкніться, щоб відкрити, або зупиніть тут",
        "es" to "Toque para abrir o deténgalo desde aquí",
        "pt-BR" to "Toque para abrir ou pare por aqui",
        "de" to "Zum Öffnen tippen oder hier stoppen",
        "fr" to "Touchez pour ouvrir, ou arrêtez d’ici",
        "tr" to "Açmak için dokunun veya buradan durdurun",
        "id" to "Ketuk untuk membuka, atau hentikan dari sini",
        "pl" to "Dotknij, aby otworzyć, lub zatrzymaj tutaj",
        "ru" to "Нажмите, чтобы открыть, или остановите здесь",
    )
    private val FILMING = mapOf(
        "en" to "Also takes pictures of the screen",
        "uk" to "Також робить знімки екрана",
        "es" to "También hace capturas de pantalla",
        "pt-BR" to "Também faz capturas de tela",
        "de" to "Macht auch Bildschirmfotos",
        "fr" to "Prend aussi des captures d’écran",
        "tr" to "Ekran görüntüsü de alıyor",
        "id" to "Juga mengambil gambar layar",
        "pl" to "Robi też zrzuty ekranu",
        "ru" to "Также делает снимки экрана",
    )
    private val STOP = mapOf(
        "en" to "Stop",
        "uk" to "Зупинити",
        "es" to "Detener",
        "pt-BR" to "Parar",
        "de" to "Stoppen",
        "fr" to "Arrêter",
        "tr" to "Durdur",
        "id" to "Hentikan",
        "pl" to "Zatrzymaj",
        "ru" to "Остановить",
    )
    private val CLEAR_LIST = mapOf(
        "en" to "Clear the list",
        "uk" to "Очистити список",
        "es" to "Borrar la lista",
        "pt-BR" to "Limpar a lista",
        "de" to "Liste leeren",
        "fr" to "Effacer la liste",
        "tr" to "Listeyi temizle",
        "id" to "Hapus daftar",
        "pl" to "Wyczyść listę",
        "ru" to "Очистить список",
    )
    private val RESUME = mapOf(
        "en" to "Resume capture",
        "uk" to "Відновити перехоплення",
        "es" to "Reanudar la captura",
        "pt-BR" to "Retomar a captura",
        "de" to "Aufzeichnung fortsetzen",
        "fr" to "Reprendre la capture",
        "tr" to "Yakalamayı sürdür",
        "id" to "Lanjutkan penangkapan",
        "pl" to "Wznów przechwytywanie",
        "ru" to "Возобновить перехват",
    )
    private val CHANNEL = mapOf(
        "en" to "Capture",
        "uk" to "Перехоплення",
        "es" to "Captura",
        "pt-BR" to "Captura",
        "de" to "Aufzeichnung",
        "fr" to "Capture",
        "tr" to "Yakalama",
        "id" to "Penangkapan",
        "pl" to "Przechwytywanie",
        "ru" to "Перехват",
    )
    private val DESKTOP_CHANNEL = mapOf(
        "en" to "Desktop mode",
        "uk" to "Десктоп-режим",
        "es" to "Modo escritorio",
        "pt-BR" to "Modo desktop",
        "de" to "Desktop-Modus",
        "fr" to "Mode bureau",
        "tr" to "Masaüstü modu",
        "id" to "Mode desktop",
        "pl" to "Tryb desktopowy",
        "ru" to "Десктоп-режим",
    )
    private val DESKTOP_ON = mapOf(
        "en" to "Desktop mode is on",
        "uk" to "Десктоп-режим увімкнено",
        "es" to "El modo escritorio está activado",
        "pt-BR" to "O modo desktop está ativado",
        "de" to "Desktop-Modus ist an",
        "fr" to "Le mode bureau est activé",
        "tr" to "Masaüstü modu açık",
        "id" to "Mode desktop aktif",
        "pl" to "Tryb desktopowy jest włączony",
        "ru" to "Десктоп-режим включён",
    )
    private val DESKTOP_WAITING_WIFI = mapOf(
        "en" to "Waiting for Wi-Fi",
        "uk" to "Очікує Wi-Fi",
        "es" to "Esperando Wi-Fi",
        "pt-BR" to "Aguardando Wi-Fi",
        "de" to "Warten auf WLAN",
        "fr" to "En attente du Wi-Fi",
        "tr" to "Wi-Fi bekleniyor",
        "id" to "Menunggu Wi-Fi",
        "pl" to "Oczekiwanie na Wi-Fi",
        "ru" to "Ожидает Wi-Fi",
    )
    /** With "%d" for the port. */
    private val DESKTOP_CANNOT_LISTEN = mapOf(
        "en" to "Wi-Fi · cannot listen on port %d",
        "uk" to "Wi-Fi · не вдалося відкрити порт %d",
        "es" to "Wi-Fi · no se puede escuchar en el puerto %d",
        "pt-BR" to "Wi-Fi · não foi possível escutar na porta %d",
        "de" to "WLAN · Port %d kann nicht geöffnet werden",
        "fr" to "Wi-Fi · impossible d’écouter sur le port %d",
        "tr" to "Wi-Fi · %d numaralı port dinlenemiyor",
        "id" to "Wi-Fi · tidak dapat membuka port %d",
        "pl" to "Wi-Fi · nie można nasłuchiwać na porcie %d",
        "ru" to "Wi-Fi · не удалось открыть порт %d",
    )
    private val TURN_OFF = mapOf(
        "en" to "Turn off",
        "uk" to "Вимкнути",
        "es" to "Desactivar",
        "pt-BR" to "Desativar",
        "de" to "Ausschalten",
        "fr" to "Désactiver",
        "tr" to "Kapat",
        "id" to "Matikan",
        "pl" to "Wyłącz",
        "ru" to "Выключить",
    )

    /** Picture-in-picture buttons for a held request. */
    private val LET_THROUGH = mapOf(
        "en" to "Let through",
        "uk" to "Пропустити",
        "es" to "Dejar pasar",
        "pt-BR" to "Deixar passar",
        "de" to "Durchlassen",
        "fr" to "Laisser passer",
        "tr" to "Geçir",
        "id" to "Loloskan",
        "pl" to "Przepuść",
        "ru" to "Пропустить",
    )
    private val DROP = mapOf(
        "en" to "Drop",
        "uk" to "Відкинути",
        "es" to "Descartar",
        "pt-BR" to "Descartar",
        "de" to "Verwerfen",
        "fr" to "Rejeter",
        "tr" to "Reddet",
        "id" to "Tolak",
        "pl" to "Odrzuć",
        "ru" to "Отклонить",
    )

    private val HELD_CHANNEL = mapOf(
        "en" to "Held requests",
        "uk" to "Утримані запити",
        "es" to "Solicitudes retenidas",
        "pt-BR" to "Requisições retidas",
        "de" to "Angehaltene Anfragen",
        "fr" to "Requêtes retenues",
        "tr" to "Bekletilen istekler",
        "id" to "Permintaan yang ditahan",
        "pl" to "Wstrzymane żądania",
        "ru" to "Задержанные запросы",
    )
    private val EDIT = mapOf(
        "en" to "Edit",
        "uk" to "Змінити",
        "es" to "Editar",
        "pt-BR" to "Editar",
        "de" to "Bearbeiten",
        "fr" to "Modifier",
        "tr" to "Düzenle",
        "id" to "Edit",
        "pl" to "Edytuj",
        "ru" to "Изменить",
    )
    private val NOT_HELD = mapOf(
        "en" to "This request is no longer held",
        "uk" to "Цей запит уже не утримується",
        "es" to "Esta solicitud ya no está retenida",
        "pt-BR" to "Esta requisição não está mais retida",
        "de" to "Diese Anfrage wird nicht mehr angehalten",
        "fr" to "Cette requête n’est plus retenue",
        "tr" to "Bu istek artık bekletilmiyor",
        "id" to "Permintaan ini sudah tidak ditahan",
        "pl" to "To żądanie nie jest już wstrzymane",
        "ru" to "Этот запрос уже не задержан",
    )

    fun heldChannel(c: Context) = pick(c, HELD_CHANNEL)
    fun edit(c: Context) = pick(c, EDIT)
    fun notHeld(c: Context) = pick(c, NOT_HELD)
    fun letThrough(c: Context) = pick(c, LET_THROUGH)
    fun drop(c: Context) = pick(c, DROP)
    fun capturing(c: Context) = pick(c, CAPTURING)
    fun capturingHint(c: Context) = pick(c, CAPTURING_HINT)
    fun filming(c: Context) = pick(c, FILMING)
    fun stop(c: Context) = pick(c, STOP)
    fun clearList(c: Context) = pick(c, CLEAR_LIST)
    fun resume(c: Context) = pick(c, RESUME)
    fun channel(c: Context) = pick(c, CHANNEL)
    fun desktopChannel(c: Context) = pick(c, DESKTOP_CHANNEL)
    fun desktopOn(c: Context) = pick(c, DESKTOP_ON)
    fun desktopWaitingWifi(c: Context) = pick(c, DESKTOP_WAITING_WIFI)
    fun desktopCannotListen(c: Context, port: Int) = pick(c, DESKTOP_CANNOT_LISTEN).replace("%d", port.toString())
    fun turnOff(c: Context) = pick(c, TURN_OFF)
}
