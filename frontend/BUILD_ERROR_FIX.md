# Fix: Error de build Android — `permission_handler_android`

## ¿Qué pasó?

Después de añadir `permission_handler: ^12.0.1` al proyecto (commit `d8611b7`), el build de Android falla con:

```
Could not determine the dependencies of task ':permission_handler_android:compileDebugJavaWithJavac'.
> Cannot query the value of this provider because it has no value available.
```

## Causa raíz

**Es un bug del paquete `permission_handler_android 13.0.1`** (publicado en pub.dev por Baseflow), no de Android Studio ni del proyecto.

El paquete usa valores hardcodeados en su `build.gradle`:

```groovy
// ❌ Así viene por defecto (roto con AGP 8.7+ y Flutter moderno)
compileSdkVersion 35
minSdkVersion 19
```

Todos los demás plugins de Flutter (como `geolocator_android`) usan las propiedades del SDK de Flutter:

```groovy
// ✅ Así deberían estar
compileSdk flutter.compileSdkVersion
minSdk flutter.minSdkVersion
```

Con el Android Gradle Plugin (AGP) 8.7+ y Gradle 8.9+, el valor hardcodeado crea un `Provider` de classpath que nunca recibe su valor → el build falla en la fase de resolución de dependencias de la tarea, **antes incluso de compilar**.

## Causa secundaria (específica de alguna máquina)

Si además tienes **Java 25** instalado y configurado como JDK de Gradle, el Kotlin compiler (`2.2.20`) no puede parsear la versión `25.0.2` y lanza:

```
java.lang.IllegalArgumentException: 25.0.2
    at org.jetbrains.kotlin.com.intellij.util.lang.JavaVersion.parse
```

**Solución**: usar Java 21 para Gradle. El archivo `C:\Users\<tu_usuario>\.gradle\gradle.properties` (nunca va a git) lo fuerza:

```properties
org.gradle.java.home=C:\\Program Files\\Microsoft\\jdk-21.0.10.7-hotspot
```

## Cambios aplicados al proyecto

### 1. `android/settings.gradle.kts` — AGP bajado de 8.11.1 a 8.7.0
```kotlin
// Antes
id("com.android.application") version "8.11.1" apply false

// Después
id("com.android.application") version "8.7.0" apply false
```

### 2. `android/app/build.gradle.kts` — minSdk explícito
```kotlin
// Antes
minSdk = flutter.minSdkVersion

// Después
minSdk = 21  // permission_handler requiere mínimo 21
```

## Parche manual necesario en la caché de pub

Editar el archivo:
```
C:\Users\<tu_usuario>\AppData\Local\Pub\Cache\hosted\pub.dev\permission_handler_android-13.0.1\android\build.gradle
```

Reemplazar el contenido completo por:

```groovy
group = 'com.baseflow.permissionhandler'
version = '1.0'

apply plugin: 'com.android.library'

android {
    namespace = 'com.baseflow.permissionhandler'
    compileSdk = flutter.compileSdkVersion

    compileOptions {
        sourceCompatibility = JavaVersion.VERSION_17
        targetCompatibility = JavaVersion.VERSION_17
    }

    defaultConfig {
        minSdk = flutter.minSdkVersion
    }
}
```

> ⚠️ **Este parche está en la caché global de pub, no en el repositorio.**
> Si alguien ejecuta `flutter pub cache clean`, se perderá y el error volverá.
> En ese caso, repetir este paso manualmente.

## Cuándo se resolverá definitivamente

Cuando el equipo de Baseflow publique una versión de `permission_handler_android` posterior a `13.0.1` que use `flutter.compileSdkVersion` en lugar del valor hardcodeado `35`. Cuando eso pase, actualizar `permission_handler` en `pubspec.yaml` y el parche ya no será necesario.
