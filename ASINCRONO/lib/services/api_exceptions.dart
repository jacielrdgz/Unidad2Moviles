/// Errores que la capa de servicios entrega a la UI.
/// Cada uno lleva un mensaje listo para mostrar al usuario.
sealed class ApiException implements Exception {
  final String mensaje;
  const ApiException(this.mensaje);

  @override
  String toString() => mensaje;
}

class SinConexionException extends ApiException {
  const SinConexionException()
    : super('Sin conexión a internet. Revisa tu red e inténtalo de nuevo.');
}

class TiempoAgotadoException extends ApiException {
  const TiempoAgotadoException()
    : super('El servidor tardó demasiado en responder (timeout).');
}

class ApiKeyInvalidaException extends ApiException {
  const ApiKeyInvalidaException()
    : super(
        'API key inválida o sin activar (error 401). '
        'Las keys nuevas tardan hasta 2 horas en activarse.',
      );
}

class NoEncontradoException extends ApiException {
  const NoEncontradoException()
    : super('No se encontró el recurso solicitado (error 404).');
}

class ServidorException extends ApiException {
  final int codigo;
  const ServidorException(this.codigo)
    : super('El servidor de clima no está disponible (error $codigo).');
}

class RespuestaInvalidaException extends ApiException {
  const RespuestaInvalidaException()
    : super('La respuesta del servidor no tiene el formato esperado.');
}

class UbicacionException extends ApiException {
  const UbicacionException(super.mensaje);
}
