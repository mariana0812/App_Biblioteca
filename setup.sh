#!/bin/sh
set -e
flutter create --org com.mari --project-name gestor_libros --platforms=windows,android,ios,macos,linux .
flutter pub get
case "$(uname)" in
  Darwin) flutter run -d macos ;;
  *) flutter run -d linux ;;
esac
