buildscript {
    repositories {
        google()
        mavenCentral()
    }
    dependencies {
        classpath("com.android.tools.build:gradle:8.9.1")
    }
}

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

subprojects {
    val fixNamespace = {
        if (project.plugins.hasPlugin("com.android.library") || project.plugins.hasPlugin("com.android.application")) {
            val android = project.extensions.getByName("android") as com.android.build.gradle.BaseExtension
            
            // Fix for namespace issue in older plugins (AGP 8.0+ requirement)
            if (android.namespace == null) {
                // Try to find the package name from manifest file
                val manifestFiles = listOf(
                    project.file("src/main/AndroidManifest.xml"),
                    project.file("AndroidManifest.xml")
                )
                
                var resolvedNamespace: String? = null
                for (manifestFile in manifestFiles) {
                    if (manifestFile.exists()) {
                        val manifestContent = manifestFile.readText()
                        val packageMatch = Regex("package=\"([^\"]+)\"").find(manifestContent)
                        if (packageMatch != null) {
                            resolvedNamespace = packageMatch.groupValues[1]
                            break
                        }
                    }
                }
                
                // Fallback for isar_flutter_libs or other edge cases
                if (resolvedNamespace == null && project.name == "isar_flutter_libs") {
                    resolvedNamespace = "dev.isar.isar_flutter_libs"
                }
                
                if (resolvedNamespace != null) {
                    android.namespace = resolvedNamespace
                }
            }

            // Force removal of package attribute from manifest for AGP 8.0+
            android.sourceSets.all {
                val manifestFile = manifest.srcFile
                if (manifestFile.exists()) {
                    val content = manifestFile.readText()
                    if (content.contains("package=")) {
                        val newContent = content.replace(Regex("\\s*package=\"[^\"]*\""), "")
                        manifestFile.writeText(newContent)
                    }
                }
            }
        }
    }
    
    project.plugins.withId("com.android.library") { fixNamespace() }
    project.plugins.withId("com.android.application") { fixNamespace() }
}

tasks.register<Delete>("clean") {
    delete(rootProject.layout.buildDirectory)
}
