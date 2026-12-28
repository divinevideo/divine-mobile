allprojects {
    repositories {
        google()
        mavenCentral()
        // Each server below is asked only for the groups it hosts. Gradle stops
        // at the first server error, and Flutter's own repository comes later,
        // so without the filters an outage here also breaks builds that need
        // nothing from these servers.
        // Guardian Project Maven repo for ProofMode library
        maven {
            url = uri("https://raw.githubusercontent.com/guardianproject/gpmaven/master")
            content { includeGroup("org.witness") }
        }
        // Zendesk Maven repo for Support SDK
        maven {
            url = uri("https://zendesk.jfrog.io/zendesk/repo")
            content {
                includeGroup("com.zendesk")
                includeGroup("com.zendesk.belvedere2")
            }
        }
    }
}

val newBuildDir: Directory = rootProject.layout.buildDirectory.dir("../../build").get()
rootProject.layout.buildDirectory.value(newBuildDir)

subprojects {
    val newSubprojectBuildDir: Directory = newBuildDir.dir(project.name)
    project.layout.buildDirectory.value(newSubprojectBuildDir)

    // AGP 9 checks library AAR metadata in debug and release builds. These
    // plugins compile below the SDK required by Flutter's AndroidX
    // dependencies (android_content_provider) or our Media3 pin (just_audio).
    if (name == "android_content_provider" || name == "just_audio") {
        pluginManager.withPlugin("com.android.library") {
            extensions.configure<com.android.build.api.variant.LibraryAndroidComponentsExtension> {
                finalizeDsl { library ->
                    if ((library.compileSdk ?: 0) < 36) library.compileSdk = 36
                }
            }
        }
    }
}
subprojects {
    project.evaluationDependsOn(":app")
}

subprojects {
    configurations.configureEach {
        resolutionStrategy.eachDependency {
            if (requested.group == "androidx.media3") {
                useVersion("1.11.1")
            }
        }
    }
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
