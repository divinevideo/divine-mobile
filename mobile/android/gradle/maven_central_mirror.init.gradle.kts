// Makes a CI build download from Google's mirror instead of Maven Central.
//
// Maven Central limits downloads per IP address, and GitHub's runners share
// theirs, so it can answer 429 to a job's very first request and keep doing so
// for more than ten minutes. The mirror is a full copy in Google Cloud Storage,
// synced several times a day, so a version released in the last few hours can
// still be missing:
// https://storage-download.googleapis.com/maven-central/index.html
//
// Maven Central is replaced, not kept as a fallback. Gradle asks every
// repository when a dependency has a version range, and fails on a 429 without
// asking the next one.
//
// For test jobs only. Release builds must not use this script.

val mirrorUrl = "https://maven-central.storage-download.googleapis.com/maven2/"
val centralHosts = setOf("repo.maven.apache.org", "repo1.maven.org")
val pluginPortalHost = "plugins.gradle.org"

fun ArtifactRepository.host() = (this as? MavenArtifactRepository)?.url?.host

fun RepositoryHandler.addMirrorFirst() {
    if (any { it.host() == uri(mirrorUrl).host }) return
    val mirror = maven {
        name = "Google mirror of Maven Central"
        setUrl(mirrorUrl)
    }
    remove(mirror)
    addFirst(mirror)
}

fun RepositoryHandler.useMirror() = all {
    when (host()) {
        in centralHosts -> (this as MavenArtifactRepository).setUrl(mirrorUrl)
        // The plugin portal redirects to Maven Central for everything that is
        // published there, so the mirror has to be asked first.
        pluginPortalHost -> addMirrorFirst()
    }
}

beforeSettings {
    buildscript.repositories.useMirror()
    pluginManagement.repositories.useMirror()
    dependencyResolutionManagement.repositories.useMirror()
}

settingsEvaluated {
    // Gradle uses the plugin portal on its own only while a build declares no
    // plugin repository, as Flutter's own Gradle plugin build does.
    if (pluginManagement.repositories.isEmpty()) {
        pluginManagement.repositories.gradlePluginPortal()
    }
}

beforeProject {
    buildscript.repositories.useMirror()
    repositories.useMirror()
    // Robolectric downloads its Android runtime itself while the tests run, so
    // the repositories above do not apply to it.
    tasks.withType<Test>().configureEach {
        systemProperty("robolectric.dependency.repo.url", mirrorUrl)
    }
}
