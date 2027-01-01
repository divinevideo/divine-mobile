package co.openvine.app

import android.app.ActivityManager
import android.content.Context
import android.content.Intent
import android.content.pm.ActivityInfo
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.os.StatFs
import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyProperties
import android.util.Log
import android.window.OnBackInvokedCallback
import co.openvine.app.proofmode.HardwareAttestation
import co.openvine.app.videoeffects.AdjustVideoEffect
import co.openvine.app.videoeffects.AnaglyphVideoEffect
import co.openvine.app.videoeffects.AnamorphicVideoEffect
import co.openvine.app.videoeffects.AsciiVideoEffect
import co.openvine.app.videoeffects.AuroraVideoEffect
import co.openvine.app.videoeffects.BassHitVideoEffect
import co.openvine.app.videoeffects.BlackHoleVideoEffect
import co.openvine.app.videoeffects.BlackLightVideoEffect
import co.openvine.app.videoeffects.BlastVideoEffect
import co.openvine.app.videoeffects.BlueprintVideoEffect
import co.openvine.app.videoeffects.BricksVideoEffect
import co.openvine.app.videoeffects.BrokenScreenVideoEffect
import co.openvine.app.videoeffects.BurningMotionVideoEffect
import co.openvine.app.videoeffects.CamcorderVideoEffect
import co.openvine.app.videoeffects.CctvVideoEffect
import co.openvine.app.videoeffects.ChalkboardVideoEffect
import co.openvine.app.videoeffects.ColorSplashVideoEffect
import co.openvine.app.videoeffects.ComicVideoEffect
import co.openvine.app.videoeffects.ConfettiCannonVideoEffect
import co.openvine.app.videoeffects.CrossStitchVideoEffect
import co.openvine.app.videoeffects.DayNightVideoEffect
import co.openvine.app.videoeffects.DeepFriedVideoEffect
import co.openvine.app.videoeffects.DigitalRainVideoEffect
import co.openvine.app.videoeffects.DiscoVideoEffect
import co.openvine.app.videoeffects.DivineClipTransitions
import co.openvine.app.videoeffects.DoodleNotebookVideoEffect
import co.openvine.app.videoeffects.DropsVideoEffect
import co.openvine.app.videoeffects.EchoVideoEffect
import co.openvine.app.videoeffects.EffectShapeMasks
import co.openvine.app.videoeffects.EightBitVideoEffect
import co.openvine.app.videoeffects.EmbossVideoEffect
import co.openvine.app.videoeffects.EmojiMosaicVideoEffect
import co.openvine.app.videoeffects.EmojiRainVideoEffect
import co.openvine.app.videoeffects.EndlessZoomVideoEffect
import co.openvine.app.videoeffects.FilmBurnVideoEffect
import co.openvine.app.videoeffects.FirelightVideoEffect
import co.openvine.app.videoeffects.FisheyeVideoEffect
import co.openvine.app.videoeffects.FlutedGlassVideoEffect
import co.openvine.app.videoeffects.FourSeasonsVideoEffect
import co.openvine.app.videoeffects.FrostVideoEffect
import co.openvine.app.videoeffects.FrostedGlassVideoEffect
import co.openvine.app.videoeffects.FrozenWindowVideoEffect
import co.openvine.app.videoeffects.FunhouseMirrorVideoEffect
import co.openvine.app.videoeffects.GhostsVideoEffect
import co.openvine.app.videoeffects.HandheldSwayVideoEffect
import co.openvine.app.videoeffects.HandheldVideoEffect
import co.openvine.app.videoeffects.HeartBokehVideoEffect
import co.openvine.app.videoeffects.HeartbeatVideoEffect
import co.openvine.app.videoeffects.HeatHazeVideoEffect
import co.openvine.app.videoeffects.HologramVideoEffect
import co.openvine.app.videoeffects.InsectEyeVideoEffect
import co.openvine.app.videoeffects.InstantPhotoVideoEffect
import co.openvine.app.videoeffects.IntroOutroVideoEffect
import co.openvine.app.videoeffects.KnittedVideoEffect
import co.openvine.app.videoeffects.LaserVideoEffect
import co.openvine.app.videoeffects.LedWallVideoEffect
import co.openvine.app.videoeffects.LensFlareVideoEffect
import co.openvine.app.videoeffects.LightLeakVideoEffect
import co.openvine.app.videoeffects.LightRaysVideoEffect
import co.openvine.app.videoeffects.LightningVideoEffect
import co.openvine.app.videoeffects.LineReliefVideoEffect
import co.openvine.app.videoeffects.LookVideoEffect
import co.openvine.app.videoeffects.MirrorLakeVideoEffect
import co.openvine.app.videoeffects.NeonEdgesVideoEffect
import co.openvine.app.videoeffects.NeonFrameVideoEffect
import co.openvine.app.videoeffects.NightVisionVideoEffect
import co.openvine.app.videoeffects.PaintVideoEffect
import co.openvine.app.videoeffects.PaperCutVideoEffect
import co.openvine.app.videoeffects.ParticlesVideoEffect
import co.openvine.app.videoeffects.PassingCarVideoEffect
import co.openvine.app.videoeffects.PencilSketchVideoEffect
import co.openvine.app.videoeffects.PhotoRainVideoEffect
import co.openvine.app.videoeffects.PixelDustVideoEffect
import co.openvine.app.videoeffects.PixelSortVideoEffect
import co.openvine.app.videoeffects.PixelStretchVideoEffect
import co.openvine.app.videoeffects.PoliceLightsVideoEffect
import co.openvine.app.videoeffects.PopArtVideoEffect
import co.openvine.app.videoeffects.PrismVideoEffect
import co.openvine.app.videoeffects.RainbowCycleVideoEffect
import co.openvine.app.videoeffects.RippleVideoEffect
import co.openvine.app.videoeffects.RisoVideoEffect
import co.openvine.app.videoeffects.RobotVisionVideoEffect
import co.openvine.app.videoeffects.SandDrawingVideoEffect
import co.openvine.app.videoeffects.SandstormVideoEffect
import co.openvine.app.videoeffects.ScratchArtVideoEffect
import co.openvine.app.videoeffects.ShaderEffectCheckChannel
import co.openvine.app.videoeffects.ShaderFileVideoEffect
import co.openvine.app.videoeffects.ShatteredGlassVideoEffect
import co.openvine.app.videoeffects.SlowZoomVideoEffect
import co.openvine.app.videoeffects.SnowCoverVideoEffect
import co.openvine.app.videoeffects.SparklerVideoEffect
import co.openvine.app.videoeffects.SpeedLinesVideoEffect
import co.openvine.app.videoeffects.SpinBlurVideoEffect
import co.openvine.app.videoeffects.SpotlightVideoEffect
import co.openvine.app.videoeffects.StainedGlassVideoEffect
import co.openvine.app.videoeffects.StarGlintVideoEffect
import co.openvine.app.videoeffects.StylizedLookVideoEffect
import co.openvine.app.videoeffects.SwirlVideoEffect
import co.openvine.app.videoeffects.ThermalVideoEffect
import co.openvine.app.videoeffects.Tilt3dVideoEffect
import co.openvine.app.videoeffects.TiltShiftVideoEffect
import co.openvine.app.videoeffects.TimeVideoEffects
import co.openvine.app.videoeffects.TinyPlanetVideoEffect
import co.openvine.app.videoeffects.TunnelVideoEffect
import co.openvine.app.videoeffects.UnderwaterVideoEffect
import co.openvine.app.videoeffects.VideoCubeVideoEffect
import co.openvine.app.videoeffects.VinylVideoEffect
import co.openvine.app.videoeffects.WebcamVideoEffect
import co.openvine.app.videoeffects.WindowLightVideoEffect
import co.openvine.app.videoeffects.XRayVideoEffect
import co.openvine.app.videoeffects.ZoetropeVideoEffect
import co.openvine.app.videoeffects.ZoomBlurVideoEffect
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import org.witness.proofmode.ProofMode
import java.io.File
import zendesk.core.Zendesk
import zendesk.core.Identity
import zendesk.core.AnonymousIdentity
import zendesk.core.JwtIdentity
import zendesk.support.Support
import zendesk.support.requestlist.RequestListActivity
import zendesk.support.request.RequestActivity
import zendesk.support.RequestProvider
import zendesk.support.UploadProvider
import zendesk.support.UploadResponse
import zendesk.support.CreateRequest
import zendesk.support.Request
import zendesk.support.CustomField
import com.zendesk.service.ZendeskCallback
import com.zendesk.service.ErrorResponse
import kotlinx.coroutines.CoroutineScope
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.SupervisorJob
import kotlinx.coroutines.cancel
import kotlinx.coroutines.launch
import kotlin.coroutines.cancellation.CancellationException
import java.security.KeyPairGenerator
import java.security.KeyStore
import java.security.MessageDigest
import java.security.cert.X509Certificate

class MainActivity : FlutterFragmentActivity() {
    companion object {
        private const val NAVIGATION_CHANNEL = "org.openvine/navigation"
        private const val NAV_TAG = "OpenVineNavigation"
        private const val INSTALL_SOURCE_CHANNEL = "divine/install_source"
        private const val INSTALL_SOURCE_TAG = "OpenVineInstallSource"
        private const val DEVICE_MEMORY_CHANNEL = "divine/device_memory"
        private const val DEVICE_STORAGE_CHANNEL = "divine/device_storage"

        // AdaptiveBreakpoints.large in lib/ui/adaptive_layout.dart.
        private const val LARGE_SCREEN_MIN_SMALLEST_WIDTH_DP = 600
    }

    private var navigationChannel: MethodChannel? = null
    private var backCallback: OnBackInvokedCallback? = null
    @Volatile private var isActivityDestroyed = false
    private val PROOFMODE_CHANNEL = "org.openvine/proofmode"
    private val ZENDESK_CHANNEL = "com.openvine/zendesk_support"
    private val PROOFMODE_TAG = "OpenVineProofMode"
    private val ZENDESK_TAG = "OpenVineZendesk"

    // Lifecycle-aware scope: cancelled in onDestroy to prevent post-detach crashes
    private val activityScope = CoroutineScope(Dispatchers.IO + SupervisorJob())

    // NIP-55 Android Signer plugin
    private var nostrSignerPlugin: NostrSignerPlugin? = null

    // Nostr bridge per-frame origin attestation plugin (#4105)
    private var nostrBridgeAttestationPlugin: NostrBridgeAttestationPlugin? = null

    private var shaderEffectCheckChannel: ShaderEffectCheckChannel? = null

    // Google Play in-app updates, resumed in onResume.
    private var playAppUpdatePlugin: PlayAppUpdatePlugin? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        allowRotationForLargeScreenLayout()
        super.onCreate(savedInstanceState)
    }

    /**
     * Lets a large screen rotate from the first frame (#11472).
     *
     * The manifest keeps the activity in portrait, which phones need. Left to
     * Dart, a tablet held in landscape started in portrait and turned once
     * AdaptiveLayoutScope allowed rotation.
     */
    private fun allowRotationForLargeScreenLayout() {
        if (resources.configuration.smallestScreenWidthDp < LARGE_SCREEN_MIN_SMALLEST_WIDTH_DP) {
            return
        }
        requestedOrientation = ActivityInfo.SCREEN_ORIENTATION_FULL_USER
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        // Set up ProofMode platform channel
        setupProofModeChannel(flutterEngine)

        // Set up Zendesk platform channel
        setupZendeskChannel(flutterEngine)

        // Set up navigation channel for back button handling
        setupNavigationChannel(flutterEngine)

        // Set up install-source channel (Play Store / Zapstore / sideload).
        // Drives the in-app review prompt's store-install gate and the
        // AppUpdateRepository's download-URL resolution (#6296).
        setupInstallSourceChannel(flutterEngine)

        // Physical RAM, which sizes Flutter's decoded-image cache (#10301).
        setupDeviceMemoryChannel(flutterEngine)

        // Disk capacity and free space, which size the media caches.
        setupDeviceStorageChannel(flutterEngine)

        // Set up NIP-55 Android Signer plugin
        nostrSignerPlugin = NostrSignerPlugin(this, flutterEngine)

        // Audio import picker that never loads the picked file into memory (#10065).
        flutterEngine.plugins.add(AudioFilePickerPlugin())

        // Library backups, streamed to and from the document the user picks (#11841).
        flutterEngine.plugins.add(LibraryBackupFilesPlugin())

        // Tries a shader effect out before the editor offers it (#12856).
        shaderEffectCheckChannel =
            ShaderEffectCheckChannel(flutterEngine.dartExecutor.binaryMessenger)

        // Hands a video to Instagram's story composer.
        flutterEngine.plugins.add(InstagramStorySharePlugin())

        // Samples the main thread while it is blocked, for the hang log.
        flutterEngine.plugins.add(MainThreadWatchdogPlugin())

        // Installs an update from Google Play without leaving the app.
        playAppUpdatePlugin = PlayAppUpdatePlugin().also { flutterEngine.plugins.add(it) }

        // Divine's own video effects, for the editor preview and the export (#9708).
        // An effect limited to a shape draws it in the preview as the export
        // does (#11692).
        EffectShapeMasks.register()
        EchoVideoEffect.register()
        TimeVideoEffects.register()
        PixelSortVideoEffect.register()
        DeepFriedVideoEffect.register()
        PixelStretchVideoEffect.register()
        FisheyeVideoEffect.register()
        DropsVideoEffect.register()
        LightLeakVideoEffect.register()
        LightRaysVideoEffect.register()
        AnamorphicVideoEffect.register()
        PrismVideoEffect.register()
        WindowLightVideoEffect.register()
        SpotlightVideoEffect.register()
        DiscoVideoEffect.register()
        LaserVideoEffect.register()
        LightningVideoEffect.register()
        LensFlareVideoEffect.register()
        PoliceLightsVideoEffect.register()
        AuroraVideoEffect.register()
        FirelightVideoEffect.register()
        BlackLightVideoEffect.register()
        ParticlesVideoEffect.register()
        EmojiRainVideoEffect.register()
        TiltShiftVideoEffect.register()
        SwirlVideoEffect.register()
        RippleVideoEffect.register()
        FlutedGlassVideoEffect.register()
        FrostedGlassVideoEffect.register()
        TunnelVideoEffect.register()
        HeatHazeVideoEffect.register()
        ShatteredGlassVideoEffect.register()
        TinyPlanetVideoEffect.register()
        HandheldSwayVideoEffect.register()
        ZoomBlurVideoEffect.register()
        SpinBlurVideoEffect.register()
        SpeedLinesVideoEffect.register()
        BassHitVideoEffect.register()
        HeartbeatVideoEffect.register()
        SlowZoomVideoEffect.register()
        BlastVideoEffect.register()
        ComicVideoEffect.register()
        EightBitVideoEffect.register()
        AnaglyphVideoEffect.register()
        CamcorderVideoEffect.register(applicationContext.assets)
        HandheldVideoEffect.register()
        FilmBurnVideoEffect.register()
        LedWallVideoEffect.register()
        CctvVideoEffect.register(applicationContext.assets)
        RisoVideoEffect.register()
        PaintVideoEffect.register()
        PencilSketchVideoEffect.register()
        NeonEdgesVideoEffect.register()
        AsciiVideoEffect.register(applicationContext.assets)
        StainedGlassVideoEffect.register()
        ThermalVideoEffect.register()
        NightVisionVideoEffect.register()
        XRayVideoEffect.register()
        HologramVideoEffect.register()
        EmbossVideoEffect.register()
        BlueprintVideoEffect.register()
        PopArtVideoEffect.register()
        PaperCutVideoEffect.register()
        CrossStitchVideoEffect.register()
        BricksVideoEffect.register()
        IntroOutroVideoEffect.register()
        LookVideoEffect.register(applicationContext.assets)
        ShaderFileVideoEffect.register()
        ColorSplashVideoEffect.register()
        StylizedLookVideoEffect.register()
        RainbowCycleVideoEffect.register()
        AdjustVideoEffect.register()
        InstantPhotoVideoEffect.register()
        WebcamVideoEffect.register()
        BrokenScreenVideoEffect.register()
        DigitalRainVideoEffect.register()
        ChalkboardVideoEffect.register()
        UnderwaterVideoEffect.register()
        BlackHoleVideoEffect.register()
        InsectEyeVideoEffect.register()
        StarGlintVideoEffect.register()
        Tilt3dVideoEffect.register()
        FrozenWindowVideoEffect.register()
        PixelDustVideoEffect.register()
        RobotVisionVideoEffect.register()
        KnittedVideoEffect.register()
        LineReliefVideoEffect.register()
        FunhouseMirrorVideoEffect.register()
        MirrorLakeVideoEffect.register()
        FrostVideoEffect.register()
        NeonFrameVideoEffect.register()
        PassingCarVideoEffect.register()
        PhotoRainVideoEffect.register()
        ScratchArtVideoEffect.register()
        VinylVideoEffect.register()
        SandstormVideoEffect.register()
        DayNightVideoEffect.register()
        FourSeasonsVideoEffect.register()
        VideoCubeVideoEffect.register()
        BurningMotionVideoEffect.register()
        EmojiMosaicVideoEffect.register()
        SandDrawingVideoEffect.register()
        SnowCoverVideoEffect.register()
        SparklerVideoEffect.register()
        GhostsVideoEffect.register()
        EndlessZoomVideoEffect.register()
        ZoetropeVideoEffect.register()
        DoodleNotebookVideoEffect.register()
        HeartBokehVideoEffect.register()
        ConfettiCannonVideoEffect.register()
        DivineClipTransitions.register()

        // Set up Nostr bridge frame attestation channel. Must run after
        // super.configureFlutterEngine (which registers WebViewFlutterPlugin via
        // GeneratedPluginRegistrant) — WebViewFlutterAndroidExternalApi.getWebView
        // returns null until that plugin is registered.
        nostrBridgeAttestationPlugin = NostrBridgeAttestationPlugin(flutterEngine)
    }

    override fun onResume() {
        super.onResume()
        playAppUpdatePlugin?.resumeInterruptedUpdate()
    }

    @Suppress("DEPRECATION")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        // Forward activity result to NIP-55 signer plugin
        if (nostrSignerPlugin?.onActivityResult(requestCode, resultCode, data) == true) {
            return
        }
        AppleSignInResultGuard.deliver(requestCode) {
            super.onActivityResult(requestCode, resultCode, data)
        }
    }

    override fun onBackPressed() {
        Log.d(NAV_TAG, "onBackPressed() called")

        // Guard against platform channel calls after activity destruction
        if (isActivityDestroyed || isFinishing) {
            super.onBackPressed()
            return
        }

        dispatchBackPressToFlutter(
            channelProvider = { navigationChannel },
            isActivityDestroyed = { isActivityDestroyed },
            isFinishing = { isFinishing },
            onFallback = {
                Log.d(NAV_TAG, "Back handling fell through to default behavior")
                super@MainActivity.onBackPressed()
            },
        )
    }

    private fun setupNavigationChannel(flutterEngine: FlutterEngine) {
        navigationChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, NAVIGATION_CHANNEL)

        // Register OnBackInvokedCallback for Android 13+ (API 33+)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            backCallback = OnBackInvokedCallback {
                handleBackPress()
            }
            onBackInvokedDispatcher.registerOnBackInvokedCallback(
                android.window.OnBackInvokedDispatcher.PRIORITY_DEFAULT,
                backCallback!!
            )
        }
    }

    private fun handleBackPress() {
        // Guard against platform channel calls after activity destruction.
        // FlutterJNI may not be attached to native after onDestroy.
        if (isActivityDestroyed || isFinishing) {
            finish()
            return
        }

        dispatchBackPressToFlutter(
            channelProvider = { navigationChannel },
            isActivityDestroyed = { isActivityDestroyed },
            isFinishing = { isFinishing },
            onFallback = { finish() },
        )
    }

    /**
     * Resolves the installer package name (e.g. "com.android.vending" for Play
     * Store, "dev.zapstore.app" for Zapstore) so the Dart side can classify
     * the install source. Returns null for sideloaded APKs or on older Android
     * versions where the installer cannot be determined.
     */
    @Suppress("DEPRECATION")
    private fun resolveInstallerPackageName(): String? {
        return try {
            // Prefer getInstallSourceInfo (Play's documented API) on Tiramisu+.
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                packageManager
                    .getInstallSourceInfo(packageName)
                    .installingPackageName
            } else {
                packageManager.getInstallerPackageName(packageName)
            }
        } catch (e: PackageManager.NameNotFoundException) {
            Log.d(INSTALL_SOURCE_TAG, "No installer package name available", e)
            null
        } catch (e: IllegalArgumentException) {
            Log.d(INSTALL_SOURCE_TAG, "Installer lookup failed", e)
            null
        }
    }

    /**
     * SHA-256 of the certificate this app is signed with, in lower case hex.
     * Google Play signs with another key than the APKs on GitHub and Zapstore,
     * and Android refuses to install one over the other.
     */
    private fun resolveSigningCertificateSha256(): String? {
        return try {
            packageManager
                .getPackageInfo(packageName, PackageManager.GET_SIGNING_CERTIFICATES)
                .signingInfo
                ?.apkContentsSigners
                ?.firstOrNull()
                ?.let { MessageDigest.getInstance("SHA-256").digest(it.toByteArray()) }
                ?.joinToString("") { "%02x".format(it) }
        } catch (e: PackageManager.NameNotFoundException) {
            Log.d(INSTALL_SOURCE_TAG, "Signing certificate lookup failed", e)
            null
        }
    }

    private fun setupInstallSourceChannel(flutterEngine: FlutterEngine) {
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            INSTALL_SOURCE_CHANNEL,
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "getInstallerPackageName" -> result.success(resolveInstallerPackageName())
                "getSigningCertificateSha256" -> result.success(resolveSigningCertificateSha256())
                else -> result.notImplemented()
            }
        }
        Log.d(INSTALL_SOURCE_TAG, "Install source channel registered")
    }

    private fun setupDeviceMemoryChannel(flutterEngine: FlutterEngine) {
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            DEVICE_MEMORY_CHANNEL,
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "getPhysicalMemoryBytes" -> {
                    val activityManager =
                        getSystemService(Context.ACTIVITY_SERVICE) as? ActivityManager
                    val info = ActivityManager.MemoryInfo()
                    activityManager?.getMemoryInfo(info)
                    // totalMem is 0 when the service is unavailable; Dart
                    // treats null as unknown and falls back to a fixed budget.
                    result.success(info.totalMem.takeIf { it > 0 })
                }
                else -> result.notImplemented()
            }
        }
    }

    private fun setupDeviceStorageChannel(flutterEngine: FlutterEngine) {
        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            DEVICE_STORAGE_CHANNEL,
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "getStorageSpace" -> {
                    // StatFs over the app's own files directory measures the
                    // volume the caches actually write to. Dart treats null
                    // as unknown and keeps the caches at their fixed maximum.
                    val space = try {
                        val stat = StatFs(filesDir.path)
                        mapOf(
                            "totalBytes" to stat.totalBytes,
                            "freeBytes" to stat.availableBytes,
                        )
                    } catch (e: IllegalArgumentException) {
                        null
                    }
                    result.success(space)
                }
                else -> result.notImplemented()
            }
        }
    }

    override fun onDestroy() {
        isActivityDestroyed = true
        activityScope.cancel()
        navigationChannel = null
        nostrSignerPlugin = null
        nostrBridgeAttestationPlugin = null
        playAppUpdatePlugin = null
        shaderEffectCheckChannel?.dispose()
        shaderEffectCheckChannel = null
        // Unregister callback when activity is destroyed
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU && backCallback != null) {
            onBackInvokedDispatcher.unregisterOnBackInvokedCallback(backCallback!!)
        }
        super.onDestroy()
    }

    private fun setupProofModeChannel(flutterEngine: FlutterEngine) {
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, PROOFMODE_CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "generateProof" -> {
                    val mediaPath = call.argument<String>("mediaPath")
                    if (mediaPath == null) {
                        result.error("INVALID_ARGUMENT", "Media path is required", null)
                        return@setMethodCallHandler
                    }

                    val mediaFile = File(mediaPath)
                    if (!mediaFile.exists()) {
                        result.error("FILE_NOT_FOUND", "Media file does not exist: $mediaPath", null)
                        return@setMethodCallHandler
                    }

                    // Run proof generation on a background thread to avoid ANR.
                    // RSA key generation (BouncyCastle BN_primality_test) is CPU-heavy.
                    val mainHandler = Handler(Looper.getMainLooper())
                    val context = this
                    Thread {
                        try {
                            Log.d(PROOFMODE_TAG, "Generating proof for: $mediaPath")
                            val mediaUri = Uri.fromFile(mediaFile)
                            val proofHash = ProofMode.generateProof(context, mediaUri)

                            mainHandler.post {
                                if (isActivityDestroyed || isFinishing) {
                                    Log.w(PROOFMODE_TAG, "Dropped proof result: activity destroyed")
                                    return@post
                                }
                                if (proofHash.isNullOrEmpty()) {
                                    Log.e(PROOFMODE_TAG, "ProofMode did not generate hash")
                                    result.error("PROOF_HASH_MISSING", "ProofMode did not generate video hash", null)
                                } else {
                                    Log.d(PROOFMODE_TAG, "Proof generated successfully: $proofHash")
                                    result.success(proofHash)
                                }
                            }
                        } catch (e: Exception) {
                            Log.e(PROOFMODE_TAG, "Failed to generate proof", e)
                            mainHandler.post {
                                if (isActivityDestroyed || isFinishing) {
                                    Log.w(PROOFMODE_TAG, "Dropped proof error: activity destroyed")
                                    return@post
                                }
                                result.error("PROOF_GENERATION_FAILED", e.message, null)
                            }
                        }
                    }.start()
                }

                "attestProof" -> {
                    val proofHash = call.argument<String>("proofHash")
                    if (proofHash == null) {
                        result.error("INVALID_ARGUMENT", "Proof hash is required", null)
                        return@setMethodCallHandler
                    }

                    // The keystore can take seconds to attest a key.
                    val mainHandler = Handler(Looper.getMainLooper())
                    val context = this
                    Thread {
                        val failure = try {
                            HardwareAttestation().attestIfMissing(
                                ProofMode.getProofDir(context, proofHash),
                                proofHash
                            )
                            null
                        } catch (e: Exception) {
                            Log.w(PROOFMODE_TAG, "Device attestation failed", e)
                            e
                        }
                        mainHandler.post {
                            if (isActivityDestroyed || isFinishing) return@post
                            if (failure == null) {
                                result.success(null)
                            } else {
                                result.error("ATTESTATION_FAILED", failure.toString(), null)
                            }
                        }
                    }.start()
                }

                "getProofDir" -> {
                    val proofHash = call.argument<String>("proofHash")
                    if (proofHash == null) {
                        result.error("INVALID_ARGUMENT", "Proof hash is required", null)
                        return@setMethodCallHandler
                    }

                    try {
                        val proofDir = ProofMode.getProofDir(this, proofHash)
                        if (proofDir != null && proofDir.exists()) {
                            result.success(proofDir.absolutePath)
                        } else {
                            result.success(null)
                        }
                    } catch (e: Exception) {
                        Log.e(PROOFMODE_TAG, "Failed to get proof directory", e)
                        result.error("GET_PROOF_DIR_FAILED", e.message, null)
                    }
                }

                "isAvailable" -> {
                    // ProofMode is always available on Android when library is included
                    result.success(true)
                }

                else -> {
                    result.notImplemented()
                }
            }
        }
    }



    private fun setupZendeskChannel(flutterEngine: FlutterEngine) {
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, ZENDESK_CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "initialize" -> {
                    val args = call.arguments as? Map<*, *>
                    val appId = args?.get("appId") as? String
                    val clientId = args?.get("clientId") as? String
                    val zendeskUrl = args?.get("zendeskUrl") as? String

                    if (appId == null || clientId == null || zendeskUrl == null) {
                        result.error("INVALID_ARGUMENT", "appId, clientId, and zendeskUrl are required", null)
                        return@setMethodCallHandler
                    }

                    try {
                        Log.d(ZENDESK_TAG, "Initializing Zendesk with URL: $zendeskUrl")

                        // Initialize Zendesk Core SDK
                        Zendesk.INSTANCE.init(this, zendeskUrl, appId, clientId)

                        // Initialize Support SDK
                        Support.INSTANCE.init(Zendesk.INSTANCE)

                        // No identity set at init — JWT identity will be set when the user
                        // accesses support. Setting anonymous here would lock the SDK into
                        // anonymous auth mode and prevent switching to JWT later.

                        Log.d(ZENDESK_TAG, "Zendesk initialized (identity deferred to JWT)")
                        result.success(true)
                    } catch (e: Exception) {
                        Log.e(ZENDESK_TAG, "Failed to initialize Zendesk", e)
                        result.error("INITIALIZATION_FAILED", e.message, null)
                    }
                }

                "showNewTicket" -> {
                    try {
                        // Guard against launching when activity is finishing/destroyed
                        // which causes Theme.AppCompat crashes
                        if (isFinishing || isDestroyed) {
                            result.error("ACTIVITY_DESTROYED", "Activity is not available", null)
                            return@setMethodCallHandler
                        }

                        // Guard: Zendesk SDK requires an identity before showing UI.
                        // Without one the Activity crashes on launch, killing the app
                        // process (reported on Samsung Note 20 Ultra, issue #2365).
                        if (Zendesk.INSTANCE.identity == null) {
                            Log.w(ZENDESK_TAG, "No identity set — cannot show ticket screen")
                            result.error("NO_IDENTITY", "Set an identity before showing Zendesk UI", null)
                            return@setMethodCallHandler
                        }

                        // Note: Zendesk Android SDK v5.1.2 does not support pre-filling
                        // subject/tags in RequestActivity. Users must fill these in the UI.
                        // This is a known limitation of the Android SDK vs iOS SDK.
                        Log.d(ZENDESK_TAG, "Showing new ticket screen")

                        // Launch Zendesk request activity
                        RequestActivity.builder()
                            .show(this)

                        Log.d(ZENDESK_TAG, "Ticket screen shown successfully")
                        result.success(true)
                    } catch (e: Exception) {
                        Log.e(ZENDESK_TAG, "Failed to show ticket screen", e)
                        result.error("SHOW_TICKET_FAILED", e.message, null)
                    }
                }

                "showTicketList" -> {
                    try {
                        // Guard against launching when activity is finishing/destroyed
                        if (isFinishing || isDestroyed) {
                            result.error("ACTIVITY_DESTROYED", "Activity is not available", null)
                            return@setMethodCallHandler
                        }

                        // Guard: Zendesk SDK requires an identity before showing UI.
                        // Without one the Activity crashes on launch, killing the app
                        // process (reported on Samsung Note 20 Ultra, issue #2365).
                        if (Zendesk.INSTANCE.identity == null) {
                            Log.w(ZENDESK_TAG, "No identity set — cannot show ticket list")
                            result.error("NO_IDENTITY", "Set an identity before showing Zendesk UI", null)
                            return@setMethodCallHandler
                        }

                        Log.d(ZENDESK_TAG, "Showing ticket list screen")

                        // Launch Zendesk request list activity
                        RequestListActivity.builder()
                            .show(this)

                        Log.d(ZENDESK_TAG, "Ticket list shown successfully")
                        result.success(true)
                    } catch (e: Exception) {
                        Log.e(ZENDESK_TAG, "Failed to show ticket list", e)
                        result.error("SHOW_LIST_FAILED", e.message, null)
                    }
                }

                "setUserIdentity" -> {
                    val args = call.arguments as? Map<*, *>
                    val name = args?.get("name") as? String
                    val email = args?.get("email") as? String

                    if (name == null || email == null) {
                        result.error("INVALID_ARGUMENT", "name and email are required", null)
                        return@setMethodCallHandler
                    }

                    try {
                        Log.d(ZENDESK_TAG, "Setting user identity")

                        // Create anonymous identity with name and email identifiers
                        val identity: Identity = AnonymousIdentity.Builder()
                            .withNameIdentifier(name)
                            .withEmailIdentifier(email)
                            .build()
                        Zendesk.INSTANCE.setIdentity(identity)

                        Log.d(ZENDESK_TAG, "User identity set successfully")
                        result.success(true)
                    } catch (e: Exception) {
                        Log.e(ZENDESK_TAG, "Failed to set user identity", e)
                        result.error("SET_IDENTITY_FAILED", e.message, null)
                    }
                }

                "clearUserIdentity" -> {
                    try {
                        Log.d(ZENDESK_TAG, "Clearing user identity")

                        // Reset to plain anonymous identity
                        val identity: Identity = AnonymousIdentity()
                        Zendesk.INSTANCE.setIdentity(identity)

                        Log.d(ZENDESK_TAG, "User identity cleared")
                        result.success(true)
                    } catch (e: Exception) {
                        Log.e(ZENDESK_TAG, "Failed to clear user identity", e)
                        result.error("CLEAR_IDENTITY_FAILED", e.message, null)
                    }
                }

                "setJwtIdentity" -> {
                    val args = call.arguments as? Map<*, *>
                    val userToken = args?.get("userToken") as? String

                    if (userToken == null) {
                        result.error("INVALID_ARGUMENT", "userToken is required", null)
                        return@setMethodCallHandler
                    }

                    try {
                        Log.d(ZENDESK_TAG, "Setting JWT identity with user token")

                        // Pass user token (npub) to SDK - Zendesk will call our JWT endpoint to get the actual JWT
                        val identity: Identity = JwtIdentity(userToken)
                        Zendesk.INSTANCE.setIdentity(identity)

                        Log.d(ZENDESK_TAG, "JWT identity set - Zendesk will callback to get JWT")
                        result.success(true)
                    } catch (e: Exception) {
                        Log.e(ZENDESK_TAG, "Failed to set JWT identity", e)
                        result.error("SET_JWT_IDENTITY_FAILED", e.message, null)
                    }
                }

                "setAnonymousIdentity" -> {
                    try {
                        Log.d(ZENDESK_TAG, "Setting anonymous identity")

                        // Set plain anonymous identity (for non-logged-in users)
                        val identity: Identity = AnonymousIdentity()
                        Zendesk.INSTANCE.setIdentity(identity)

                        Log.d(ZENDESK_TAG, "Anonymous identity set")
                        result.success(true)
                    } catch (e: Exception) {
                        Log.e(ZENDESK_TAG, "Failed to set anonymous identity", e)
                        result.error("SET_ANONYMOUS_IDENTITY_FAILED", e.message, null)
                    }
                }

                "createTicket" -> {
                    val args = call.arguments as? Map<*, *>
                    val subject = args?.get("subject") as? String
                    val description = args?.get("description") as? String
                    val tags = (args?.get("tags") as? List<*>)?.filterIsInstance<String>() ?: emptyList()
                    val ticketFormId = (args?.get("ticketFormId") as? Number)?.toLong()
                    val customFieldsData = (args?.get("customFields") as? List<*>)?.filterIsInstance<Map<*, *>>() ?: emptyList()
                    val attachmentPaths = (args?.get("attachmentPaths") as? List<*>)?.filterIsInstance<String>() ?: emptyList()

                    if (subject == null || description == null) {
                        result.error("INVALID_ARGUMENT", "subject and description are required", null)
                        return@setMethodCallHandler
                    }

                    try {
                        Log.d(ZENDESK_TAG, "Creating ticket programmatically - subject: $subject")

                        // `Support.provider()` is also null when the SDK holds no
                        // identity, which it discards after a 401 or an identity of
                        // the wrong type. Dart can set one and retry; it cannot
                        // initialize an SDK that is already initialized.
                        if (Zendesk.INSTANCE.identity == null) {
                            result.error("NO_IDENTITY", "Set an identity before creating a ticket", null)
                            return@setMethodCallHandler
                        }

                        // Get RequestProvider from Support SDK
                        val providerStore = Support.INSTANCE.provider()
                        if (providerStore == null) {
                            result.error("SDK_NOT_INITIALIZED", "Zendesk Support SDK not initialized", null)
                            return@setMethodCallHandler
                        }
                        val provider: RequestProvider = providerStore.requestProvider()
                        val createRequest = CreateRequest()
                        createRequest.subject = subject
                        createRequest.description = description
                        createRequest.tags = tags

                        // Set ticket form ID if provided
                        if (ticketFormId != null) {
                            createRequest.ticketFormId = ticketFormId
                            Log.d(ZENDESK_TAG, "Using ticket form ID: $ticketFormId")
                        }

                        // Set custom fields if provided
                        if (customFieldsData.isNotEmpty()) {
                            val customFields = customFieldsData.mapNotNull { fieldData ->
                                val fieldId = (fieldData["id"] as? Number)?.toLong()
                                val fieldValue = fieldData["value"]
                                if (fieldId != null && fieldValue != null) {
                                    Log.d(ZENDESK_TAG, "Custom field $fieldId = $fieldValue")
                                    CustomField(fieldId, fieldValue.toString())
                                } else null
                            }
                            createRequest.customFields = customFields
                        }

                        // Zendesk SDK fires callbacks on a background thread,
                        // but Flutter platform channels require the main thread.
                        // Without this dispatch the app crashes (issue #1679).
                        val mainHandler = Handler(Looper.getMainLooper())

                        val submitRequest = {
                            provider.createRequest(createRequest, object : ZendeskCallback<Request>() {
                                override fun onSuccess(request: Request?) {
                                    mainHandler.post {
                                        if (isActivityDestroyed || isFinishing) {
                                            Log.w(ZENDESK_TAG, "Dropped ticket result: activity destroyed")
                                            return@post
                                        }
                                        Log.d(ZENDESK_TAG, "Ticket created successfully - ID: ${request?.id}")
                                        result.success(true)
                                    }
                                }

                                override fun onError(error: ErrorResponse?) {
                                    mainHandler.post {
                                        if (isActivityDestroyed || isFinishing) {
                                            Log.w(ZENDESK_TAG, "Dropped ticket error: activity destroyed")
                                            return@post
                                        }
                                        Log.e(ZENDESK_TAG, "Failed to create ticket: ${error?.reason}")
                                        // An error, not `false`, as the iOS plugin does, so Dart
                                        // sees the reason and can retry an auth failure.
                                        result.error(
                                            "CREATE_FAILED",
                                            error?.reason,
                                            zendeskCreateTicketErrorDetails(error),
                                        )
                                    }
                                }
                            })
                        }

                        if (attachmentPaths.isEmpty()) {
                            submitRequest()
                        } else {
                            Log.d(ZENDESK_TAG, "Uploading ${attachmentPaths.size} attachments before ticket creation")
                            val uploadProvider: UploadProvider = providerStore.uploadProvider()
                            uploadAttachments(uploadProvider, attachmentPaths, mainHandler) { uploadResult ->
                                uploadResult.fold(
                                    onSuccess = { tokens ->
                                        createRequest.attachments = tokens
                                        Log.d(ZENDESK_TAG, "All ${tokens.size} attachments uploaded, creating ticket")
                                        submitRequest()
                                    },
                                    onFailure = { error ->
                                        mainHandler.post {
                                            if (isActivityDestroyed || isFinishing) {
                                                Log.w(ZENDESK_TAG, "Dropped upload error: activity destroyed")
                                                return@post
                                            }
                                            Log.e(ZENDESK_TAG, "Attachment upload failed: ${error.message}")
                                            result.error("UPLOAD_FAILED", error.message, null)
                                        }
                                    }
                                )
                            }
                        }
                    } catch (e: Exception) {
                        Log.e(ZENDESK_TAG, "Failed to create ticket", e)
                        result.error("CREATE_TICKET_FAILED", e.message, null)
                    }
                }

                else -> {
                    result.notImplemented()
                }
            }
        }

        Log.d(ZENDESK_TAG, "Zendesk platform channel registered")
    }

    private fun uploadAttachments(
        uploadProvider: UploadProvider,
        paths: List<String>,
        mainHandler: Handler,
        onComplete: (Result<List<String>>) -> Unit
    ) {
        val tokens = mutableListOf<String>()

        fun uploadNext(index: Int) {
            if (index >= paths.size) {
                mainHandler.post {
                    onComplete(Result.success(tokens))
                }
                return
            }

            val path = paths[index]
            val file = File(path)
            if (!file.exists()) {
                mainHandler.post {
                    onComplete(Result.failure(Exception("Could not read the selected image")))
                }
                return
            }

            val filename = file.name
            val contentType = attachmentContentType(filename)

            uploadProvider.uploadAttachment(filename, file, contentType, object : ZendeskCallback<UploadResponse>() {
                override fun onSuccess(response: UploadResponse?) {
                    val token = response?.token
                    if (token != null) {
                        // Do not log uploadToken: short-lived Zendesk secure-download credential.
                        Log.d(ZENDESK_TAG, "Uploaded $filename successfully")
                        tokens.add(token)
                        uploadNext(index + 1)
                    } else {
                        mainHandler.post {
                            onComplete(Result.failure(Exception("Attachment upload did not return a token")))
                        }
                    }
                }

                override fun onError(error: ErrorResponse?) {
                    Log.e(ZENDESK_TAG, "Upload failed for $filename: ${error?.reason}")
                    mainHandler.post {
                        onComplete(Result.failure(Exception("Failed to upload selected image")))
                    }
                }
            })
        }

        uploadNext(0)
    }

    private fun attachmentContentType(filename: String): String {
        return when (filename.substringAfterLast('.', "").lowercase()) {
            "png" -> "image/png"
            "jpg", "jpeg" -> "image/jpeg"
            "heic" -> "image/heic"
            "heif" -> "image/heif"
            "webp" -> "image/webp"
            "gif" -> "image/gif"
            else -> "image/jpeg"
        }
    }
}

internal fun dispatchBackPressToFlutter(
    channelProvider: () -> MethodChannel?,
    isActivityDestroyed: () -> Boolean,
    isFinishing: () -> Boolean,
    onFallback: () -> Unit,
) {
    if (isActivityDestroyed() || isFinishing()) {
        onFallback()
        return
    }

    val channel = channelProvider() ?: run {
        onFallback()
        return
    }

    // Re-check immediately before invoking Flutter so we degrade safely if the
    // engine detaches between the initial back-navigation pre-check and the call.
    if (isActivityDestroyed() || isFinishing()) {
        onFallback()
        return
    }

    try {
        channel.invokeMethod("onBackPressed", null, object : MethodChannel.Result {
            override fun success(result: Any?) {
                val handled = result as? Boolean ?: false
                if (!handled) {
                    onFallback()
                }
            }

            override fun error(error: String, message: String?, details: Any?) {
                onFallback()
            }

            override fun notImplemented() {
                onFallback()
            }
        })
    } catch (e: RuntimeException) {
        runCatching {
            Log.w("OpenVineNavigation", "Back navigation invokeMethod failed after detach", e)
        }
        onFallback()
    }
}

// The Zendesk SDK answers an authentication it cannot complete with a
// synthetic 400 whose message names the failure
// (zendesk.core.ZendeskAccessInterceptor), so the status alone cannot tell it
// from a rejected request.
private val zendeskAuthFailureMarkers = listOf(
    "failed to auth user",
    "expected type of authentication",
)

// An I/O error during the token exchange comes back as the same kind of 400
// with no throwable, so only the reason marks the device offline. The SDK also
// sends it for an empty JWT user identifier, which is treated as offline too.
// "Response body was null" and "Response was 409" are real auth failures.
private const val ZENDESK_OFFLINE_TOKEN_EXCHANGE_MARKER =
    "response was null, failed to auth user"

// An identity whose type differs from the one the Zendesk SDK app is set up
// for is refused with this message, and the SDK clears its stored identity and
// settings before answering. It names the type the app expects.
private val zendeskExpectedAuthPattern =
    Regex("expected type of authentication is (jwt|anonymous)\\.", RegexOption.IGNORE_CASE)

/**
 * The `details` of the `CREATE_FAILED` error that `createTicket` raises when
 * the Zendesk SDK rejects a ticket.
 *
 * `status` is the HTTP status, or -1 when no response arrived; `networkError`
 * marks an I/O failure, including one while exchanging the token; `authFailed`
 * marks a failure to authenticate the current identity, which Dart retries
 * with another identity. `expectedAuth`, `jwt` or `anonymous`, is present only
 * when the SDK refused an identity of the wrong type, and names the type Dart
 * must set for the retry to have any chance.
 */
// `isNetworkError` is deprecated with no replacement on the interface, and
// `!isHttpError` would also count an unparseable response as offline.
@Suppress("DEPRECATION")
internal fun zendeskCreateTicketErrorDetails(error: ErrorResponse?): Map<String, Any> {
    val status = error?.status ?: ErrorResponse.NON_HTTP_ERROR
    val reason = error?.reason.orEmpty()
    val offlineDuringTokenExchange =
        reason.contains(ZENDESK_OFFLINE_TOKEN_EXCHANGE_MARKER, ignoreCase = true)
    val authFailed = !offlineDuringTokenExchange &&
        (status == 401 || zendeskAuthFailureMarkers.any { reason.contains(it, ignoreCase = true) })
    val expectedAuth = zendeskExpectedAuthPattern.find(reason)?.groupValues?.get(1)?.lowercase()
    return buildMap {
        put("status", status)
        put("networkError", error?.isNetworkError == true || offlineDuringTokenExchange)
        put("authFailed", authFailed)
        if (expectedAuth != null) put("expectedAuth", expectedAuth)
    }
}
