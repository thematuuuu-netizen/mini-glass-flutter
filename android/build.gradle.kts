allprojects {
    repositories {
        google()
        mavenCentral()
    }
}

val newBuildDir: Directory =
    rootProject.layout.buildDirectory
        .dir("../../build")
        .get()
rootProject.layout.buildDirectory.value(newBuildDir)

subprojects {
    val newSubprojectBuildDir: Directory = newBuildDir.dir(project.name)
    project.layout.buildDirectory.value(newSubprojectBuildDir)
}
subprojects {
    project.evaluationDependsOn(":app")
}
// Round 8 (Fix Prompt 9): AGP 9.3.1's bundled lint crashes while
// analyzing plugin modules — :webview_flutter_android's
// lintVitalAnalyzeRelease dies with NoSuchMethodError in JavaDocParser
// (upstream lint vs the plugin's Kotlin metadata). Skip the lintVital
// chain on plugin modules only; :app's own lintVitalRelease stays on.
subprojects {
    if (name != "app") {
        tasks.matching { it.name.startsWith("lintVital") }.configureEach {
            enabled = false
        }
    }
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
