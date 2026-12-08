<?php
/**
 * Plugin Name:       Catálogo Productos — API Flask
 * Description:       Consume la API REST Flask (IP5 → SQL Server IP7) y publica el catálogo en WordPress. Normaliza el sobre {success,data} de Flask y la lista directa del servicio .NET, respeta el modo solo lectura y expone shortcodes, un proxy REST y un panel de administración con CRUD.
 * Version:           1.0.0
 * Requires at least: 5.8
 * Requires PHP:      7.4
 * Author:            Práctica Integradora — Sistemas Distribuidos 2026
 * License:           GPL-2.0-or-later
 * License URI:       https://www.gnu.org/licenses/gpl-2.0.html
 * Text Domain:       catalogo-flask-api
 *
 * ---------------------------------------------------------------------------
 * Contrato consumido (verificado en el despliegue):
 *   GET    /api/products          -> {"success":true,"count":N,"data":[...]}
 *   GET    /api/products/{id}     -> {"success":true,"data":{...}}
 *   GET    /api/products/search?name=texto
 *   POST   /api/products          -> 201 {"success":true,"data":{...}}
 *   PUT    /api/products/{id}     -> 200 {"success":true,"data":{...}}
 *   DELETE /api/products/{id}     -> 200 {"success":true}
 *   GET    /api/health            -> diagnóstico (puede responder 404 en el VIP)
 *
 * El servicio .NET de consulta responde una lista directa en camelCase
 * ([{"id":1,"imageUrl":...,"isActive":...}]) y NO permite escritura.
 * Este plugin trata ese caso como catálogo de solo lectura, igual que el
 * cliente Flutter original.
 * ---------------------------------------------------------------------------
 */

defined( 'ABSPATH' ) || exit;

define( 'CPF_VERSION', '1.0.0' );
define( 'CPF_DEFAULT_API_URL', 'http://10.63.141.200:90/api/products' );
define( 'CPF_OPTION_URL', 'cpf_api_url' );
define( 'CPF_OPTION_CURRENCY', 'cpf_currency' );
define( 'CPF_OPTION_CACHE_TTL', 'cpf_cache_ttl' );
define( 'CPF_RESOLVED_TRANSIENT', 'cpf_collection_url' );

/**
 * Registra un detalle técnico solo cuando el sitio está en depuración.
 * Nunca se muestra al usuario: los cuerpos de error SQL del backend no se
 * exponen en la interfaz (misma regla que el cliente Flutter).
 *
 * @param string $context Etiqueta del punto de fallo.
 * @param mixed  $detail  Dato técnico opcional.
 * @return void
 */
function cpf_log( $context, $detail = null ) {
	if ( ! defined( 'WP_DEBUG' ) || ! WP_DEBUG ) {
		return;
	}
	$message = '[catalogo-flask-api] ' . $context;
	if ( null !== $detail ) {
		$message .= ' :: ' . ( is_scalar( $detail ) ? (string) $detail : wp_json_encode( $detail ) );
	}
	error_log( $message ); // phpcs:ignore WordPress.PHP.DevelopmentFunctions.error_log_error_log
}

/**
 * Longitud en caracteres (no en bytes) para respetar acentos y eñes.
 *
 * @param string $value Texto.
 * @return int
 */
function cpf_strlen( $value ) {
	$value = (string) $value;
	return function_exists( 'mb_strlen' ) ? mb_strlen( $value ) : strlen( $value );
}

/**
 * Mensajes naturales compartidos por toda la interfaz.
 */
final class CPF_Messages {
	const SIN_CONEXION        = 'No se pudo conectar con el servidor del catálogo. Se reintentará automáticamente.';
	const SIN_CONFIRMAR       = 'No se pudo confirmar el cambio. Puede haberse guardado; revisa el catálogo antes de repetirlo.';
	const SOLO_LECTURA        = 'El servicio de edición no está disponible. El catálogo está temporalmente en solo lectura.';
	const SIN_PERMISOS        = 'No tienes permiso para realizar esta acción.';
	const NO_ENCONTRADO       = 'El producto ya no está disponible. Actualiza el catálogo.';
	const COLECCION_NO_ENCONTRADA = 'No se encontró el catálogo en la dirección configurada. Revisa la URL publicada por el gateway.';
	const CONFLICTO           = 'El producto cambió mientras lo editabas. Revisa sus datos antes de guardar.';
	const DATOS_INVALIDOS       = 'No se pudieron aceptar los datos. Revisa el nombre, el precio y las existencias.';
	const DEMASIADAS_PETICIONES = 'Hay demasiadas solicitudes. Espera unos segundos antes de continuar.';
	const FORMATO               = 'La respuesta del servidor no tiene el formato esperado.';
	const RESPUESTA_INVALIDA    = 'No se pudo completar la solicitud. Contacta al administrador si el problema continúa.';
}

/**
 * Utilidades de dinero.
 *
 * Se trabaja en centavos (enteros) para evitar la aritmética de punto
 * flotante, igual que el modelo Product del cliente Flutter.
 */
final class CPF_Money {

	/**
	 * Convierte un precio crudo ("19,99" o 19.99) a centavos.
	 *
	 * @param mixed $value Valor recibido.
	 * @return int|null Centavos o null si no es válido.
	 */
	public static function to_cents( $value ) {
		$raw = str_replace( ',', '.', trim( (string) $value ) );
		if ( ! preg_match( '/^\d{1,8}(\.\d{1,2})?$/', $raw ) ) {
			return null;
		}
		$parts = explode( '.', $raw );
		$cents = ( (int) $parts[0] ) * 100;
		if ( isset( $parts[1] ) ) {
			$cents += (int) str_pad( $parts[1], 2, '0' );
		}
		return $cents;
	}

	/**
	 * Formatea centavos como "1.234,56" (sin símbolo).
	 *
	 * @param int $cents Centavos.
	 * @return string
	 */
	public static function format( $cents ) {
		$cents = (int) $cents;
		$sign  = $cents < 0 ? '-' : '';
		$cents = abs( $cents );
		return $sign . number_format( intdiv( $cents, 100 ), 0, ',', '.' ) . ',' . str_pad( (string) ( $cents % 100 ), 2, '0', STR_PAD_LEFT );
	}

	/**
	 * Precio decimal con punto ("19.99"), el formato que envía el cliente Flutter.
	 *
	 * @param mixed $value Precio.
	 * @return string|null
	 */
	public static function to_decimal_string( $value ) {
		$cents = self::to_cents( $value );
		if ( null === $cents ) {
			return null;
		}
		return intdiv( $cents, 100 ) . '.' . str_pad( (string) ( $cents % 100 ), 2, '0', STR_PAD_LEFT );
	}

	/**
	 * Convierte centavos a la cadena decimal que envía el cliente Flutter.
	 *
	 * @param int $cents Centavos.
	 * @return string
	 */
	public static function from_cents( $cents ) {
		$cents = (int) $cents;
		return intdiv( $cents, 100 ) . '.' . str_pad( (string) ( $cents % 100 ), 2, '0', STR_PAD_LEFT );
	}

	/**
	 * Convierte un precio JSON numérico a centavos.
	 *
	 * @param mixed $value Precio numérico.
	 * @return int
	 */
	public static function numeric_to_cents( $value ) {
		return (int) round( ( (float) $value ) * 100 );
	}
}

/**
 * Cliente HTTP de la API Flask.
 *
 * Toda la comunicación sale por wp_remote_request(), es decir, del servidor
 * WordPress hacia la API. Eso evita por completo CORS y el contenido mixto:
 * el navegador nunca habla con la API HTTP, solo con WordPress.
 */
final class CPF_Api_Client {

	/** @var string URL configurada, sin barra final. */
	private $base_url;

	/** @var string URL resuelta de la colección. */
	private $collection = null;

	/** @var int Tiempo máximo de espera en segundos. */
	private $timeout;

	/** @var string primary | read_only | offline */
	private $mode = 'offline';

	/** @var bool|null Disponibilidad de escritura según cabeceras. */
	private $explicit_writable = null;

	/** @var bool Disponibilidad de escritura según el formato de respuesta. */
	private $format_writable = false;

	/** @var WP_Error|null Último error registrado. */
	private $last_error = null;

	/**
	 * Si ya se determinó el modo de operación. No puede usarse
	 * $this->collection como bandera: collection_url() la asigna al construir
	 * las URLs antes de sondear el backend.
	 *
	 * @var bool
	 */
	private $capabilities_checked = false;

	/**
	 * @param string $base_url URL base del catálogo.
	 * @param int    $timeout  Segundos de espera.
	 */
	public function __construct( $base_url = null, $timeout = 8 ) {
		// Se conserva la URL tal como se configuró (incluida una barra final:
		// el gateway puede distinguir /productos/ de /productos). La barra solo
		// se recorta al construir subrutas.
		$this->base_url = trim( (string) ( null !== $base_url ? $base_url : CPF_Config::api_url() ) );
		$this->timeout  = max( 1, (int) $timeout );
	}

	/* ---------------------------------------------------------------------
	 * API pública
	 * ------------------------------------------------------------------ */

	/**
	 * Devuelve el catálogo normalizado.
	 *
	 * @param bool $force Ignorar la caché.
	 * @return array|WP_Error Lista de productos o error.
	 */
	public function get_products( $force = false ) {
		if ( ! $force ) {
			$cached = $this->read_cache();
			if ( null !== $cached ) {
				return $cached;
			}
		}

		$last_error = new WP_Error( 'cpf_formato', CPF_Messages::FORMATO );

		foreach ( $this->candidates() as $url ) {
			$response = $this->request( 'GET', $url );
			if ( is_wp_error( $response ) ) {
				$last_error = $response;
				continue;
			}

			$this->apply_capabilities( wp_remote_retrieve_headers( $response ) );
			$status = (int) wp_remote_retrieve_response_code( $response );

			// La URL configurada puede apuntar a la raíz de Flask (health) en
			// lugar de a la colección: se resuelve con GET y sin escribir nada.
			if ( 404 === $status || $this->is_health_payload( $response ) ) {
				$last_error = new WP_Error( 'cpf_no_encontrado', CPF_Messages::COLECCION_NO_ENCONTRADA, array( 'status' => 404 ) );
				continue;
			}

			$catalog = $this->decode_catalog( $response );
			if ( is_wp_error( $catalog ) ) {
				$last_error = $catalog;
				continue;
			}

			if ( $url !== $this->base_url ) {
				$this->remember_collection( $url );
			}

			$result = $this->settle_catalog( $catalog, $force );
			if ( is_wp_error( $result ) ) {
				$last_error = $result;
				continue;
			}
			return $result;
		}

		$this->mode       = 'offline';
		$this->last_error = $last_error;
		return $last_error;
	}

	/**
	 * Devuelve un producto por ID, con respaldo sobre el catálogo completo.
	 *
	 * @param int $id Identificador.
	 * @return array|WP_Error
	 */
	public function get_product( $id ) {
		$id       = (int) $id;
		$response = $this->request( 'GET', $this->item_url( $id ) );

		if ( ! is_wp_error( $response ) ) {
			$this->apply_capabilities( wp_remote_retrieve_headers( $response ) );
			$status = (int) wp_remote_retrieve_response_code( $response );
			$json   = json_decode( (string) wp_remote_retrieve_body( $response ), true );

			if ( $status >= 200 && $status < 300 && is_array( $json ) && isset( $json['data'] ) && is_array( $json['data'] ) ) {
				$product = self::normalize_product( $json['data'] );
				if ( null !== $product ) {
					return $product;
				}
			}
		}

		// El endpoint de detalle puede faltar en el VIP: se filtra el catálogo.
		$products = $this->get_products();
		if ( is_wp_error( $products ) ) {
			return $products;
		}
		foreach ( $products as $product ) {
			if ( (int) $product['id'] === $id ) {
				return $product;
			}
		}
		return new WP_Error( 'cpf_no_encontrado', CPF_Messages::NO_ENCONTRADO, array( 'status' => 404 ) );
	}

	/**
	 * Crea un producto (POST /api/products).
	 *
	 * @param array $data Datos ya validados por el llamador.
	 * @return array|WP_Error Producto creado o error.
	 */
	public function create_product( $data ) {
		$payload = $this->build_payload( $data, false );
		if ( is_wp_error( $payload ) ) {
			return $payload;
		}
		return $this->write( 'POST', $this->collection_url(), $payload );
	}

	/**
	 * Actualiza un producto (PUT /api/products/{id}).
	 *
	 * @param int   $id   Identificador.
	 * @param array $data Datos ya validados por el llamador.
	 * @return array|WP_Error
	 */
	public function update_product( $id, $data ) {
		$payload = $this->build_payload( $data, true );
		if ( is_wp_error( $payload ) ) {
			return $payload;
		}
		return $this->write( 'PUT', $this->item_url( (int) $id ), $payload );
	}

	/**
	 * Elimina lógicamente un producto (DELETE /api/products/{id}).
	 *
	 * @param int $id Identificador.
	 * @return true|WP_Error
	 */
	public function delete_product( $id ) {
		return $this->write( 'DELETE', $this->item_url( (int) $id ), null );
	}

	/**
	 * Diagnóstico de la conexión Flask → SQL Server.
	 * Puede responder 404 cuando el catálogo sí funciona: no se usa para
	 * decidir el modo de operación, solo como ayuda del administrador.
	 *
	 * @return array|WP_Error
	 */
	public function check_health() {
		$parts  = wp_parse_url( $this->base_url );
		$origin = ( isset( $parts['scheme'] ) ? $parts['scheme'] : 'http' ) . '://'
			. ( isset( $parts['host'] ) ? $parts['host'] : '' )
			. ( isset( $parts['port'] ) ? ':' . $parts['port'] : '' );

		$urls = array(
			$origin . '/api/health',
			rtrim( $this->base_url, '/' ) . '/api/health',
		);

		foreach ( array_unique( $urls ) as $url ) {
			$response = $this->request( 'GET', $url );
			if ( is_wp_error( $response ) ) {
				continue;
			}
			$status = (int) wp_remote_retrieve_response_code( $response );
			$json   = json_decode( (string) wp_remote_retrieve_body( $response ), true );
			if ( is_array( $json ) && isset( $json['status'] ) ) {
				return $this->sanitize_health( $json, $status );
			}
		}
		return new WP_Error( 'cpf_health', 'No se pudo consultar el diagnóstico (la ruta /api/health puede no estar publicada en el VIP).' );
	}

	/** @return string Modo actual: primary | read_only | offline. */
	public function get_mode() {
		return $this->mode;
	}

	/** @return bool */
	public function is_writable() {
		return 'primary' === $this->mode && $this->is_effectively_writable();
	}

	/** @return WP_Error|null */
	public function get_last_error() {
		return $this->last_error;
	}

	/** @return string URL resuelta de la colección. */
	public function get_collection_url() {
		return $this->collection_url();
	}

	/** Borra la caché del catálogo (tras una escritura o cambio de ajustes). */
	public function flush_cache() {
		delete_transient( $this->cache_key() );
	}

	/**
	 * Filtra productos por nombre, código (PRD-0001) o descripción.
	 * Se replica la búsqueda del cliente Flutter, que es local y no depende
	 * de que /api/products/search esté publicado en el VIP.
	 *
	 * @param array  $products Catálogo normalizado.
	 * @param string $term     Texto buscado.
	 * @return array
	 */
	public static function filter_products( $products, $term ) {
		$term = trim( (string) $term );
		if ( '' === $term ) {
			return $products;
		}
		$haystack_term = function_exists( 'mb_strtolower' ) ? mb_strtolower( $term ) : strtolower( $term );

		return array_values(
			array_filter(
				$products,
				static function ( $product ) use ( $haystack_term ) {
					$haystack = $product['name'] . ' ' . self::code( $product['id'] ) . ' ' . $product['description'];
					$haystack = function_exists( 'mb_strtolower' ) ? mb_strtolower( $haystack ) : strtolower( $haystack );
					return false !== strpos( $haystack, $haystack_term );
				}
			)
		);
	}

	/**
	 * Código de producto mostrado en la interfaz: PRD-0001.
	 *
	 * @param int $id Identificador.
	 * @return string
	 */
	public static function code( $id ) {
		return sprintf( 'PRD-%04d', (int) $id );
	}

	/**
	 * Normaliza un producto de cualquiera de los dos contratos reales.
	 *
	 * @param mixed $item Elemento crudo del JSON.
	 * @return array|null
	 */
	public static function normalize_product( $item ) {
		if ( ! is_array( $item ) ) {
			return null;
		}
		$price = isset( $item['price'] ) ? (float) $item['price'] : 0.0;

		$image = '';
		if ( isset( $item['image_url'] ) && is_scalar( $item['image_url'] ) ) {
			$image = (string) $item['image_url'];
		} elseif ( isset( $item['imageUrl'] ) && is_scalar( $item['imageUrl'] ) ) {
			$image = (string) $item['imageUrl'];
		}

		$active = true;
		if ( array_key_exists( 'is_active', $item ) ) {
			$active = (bool) $item['is_active'];
		} elseif ( array_key_exists( 'isActive', $item ) ) {
			$active = (bool) $item['isActive'];
		}

		return array(
			'id'          => isset( $item['id'] ) ? (int) $item['id'] : 0,
			'name'        => isset( $item['name'] ) && is_scalar( $item['name'] ) ? (string) $item['name'] : '',
			'price'       => $price,
			'price_cents' => CPF_Money::numeric_to_cents( $price ),
			'stock'       => isset( $item['stock'] ) ? (int) $item['stock'] : 0,
			'description' => isset( $item['description'] ) && is_scalar( $item['description'] ) ? (string) $item['description'] : '',
			'image_url'   => $image,
			'is_active'   => $active,
		);
	}

	/* ---------------------------------------------------------------------
	 * Transporte
	 * ------------------------------------------------------------------ */

	/**
	 * Realiza una petición HTTP a la API.
	 *
	 * @param string     $method  Verbo HTTP.
	 * @param string     $url     URL destino.
	 * @param array|null $payload Cuerpo JSON o null.
	 * @return array|WP_Error Respuesta cruda de WordPress.
	 */
	private function request( $method, $url, $payload = null ) {
		$args = array(
			'method'      => $method,
			'timeout'     => $this->timeout,
			// El cliente original nunca sigue redirecciones: una redirección
			// podría repetir una escritura en otro backend.
			'redirection' => 0,
			'headers'     => array(
				'Accept' => 'application/json',
			),
			'user-agent'  => 'WordPress/CatalogoFlaskApi ' . CPF_VERSION,
		);

		if ( null !== $payload ) {
			$args['headers']['Content-Type'] = 'application/json; charset=utf-8';
			$args['body']                    = wp_json_encode( $payload );
		}

		$response = wp_remote_request( $url, $args );

		if ( is_wp_error( $response ) ) {
			cpf_log( 'fallo de transporte ' . $method . ' ' . $url, $response->get_error_message() );
			return new WP_Error(
				'cpf_sin_conexion',
				CPF_Messages::SIN_CONEXION,
				array( 'detalle' => $response->get_error_message() )
			);
		}
		return $response;
	}

	/**
	 * Ejecuta una escritura aplicando las mismas reglas que el cliente Flutter:
	 * solo con Flask confirmado, sin reintentos y sin seguir redirecciones.
	 *
	 * @param string     $method  POST | PUT | DELETE.
	 * @param string     $url     URL destino.
	 * @param array|null $payload Cuerpo JSON.
	 * @return array|true|WP_Error
	 */
	private function write( $method, $url, $payload ) {
		// Se confirma primero que el backend de escritura está atendiendo.
		// No se usa $this->collection como bandera: collection_url() ya la
		// asignó al construir la URL, antes de entrar aquí.
		if ( ! $this->capabilities_checked ) {
			$this->get_products();
		}
		if ( ! $this->is_writable() ) {
			return new WP_Error( 'cpf_solo_lectura', CPF_Messages::SOLO_LECTURA );
		}

		$this->flush_cache();
		$response = $this->request( $method, $url, $payload );

		if ( is_wp_error( $response ) ) {
			$this->mode       = 'read_only';
			$this->last_error = $response;
			return new WP_Error( 'cpf_sin_confirmar', CPF_Messages::SIN_CONFIRMAR, array( 'detalle' => $response->get_error_message() ) );
		}

		$status = (int) wp_remote_retrieve_response_code( $response );
		$body   = (string) wp_remote_retrieve_body( $response );

		// Un POST contra una colección no publicada no significa que el
		// producto haya desaparecido: el recurso todavía no existe.
		if ( 404 === $status && 'POST' === $method ) {
			return new WP_Error( 'cpf_no_encontrado', CPF_Messages::COLECCION_NO_ENCONTRADA );
		}

		$mapped = $this->map_status_error( $status, true, $body );
		if ( is_wp_error( $mapped ) ) {
			return $mapped;
		}

		// Las cabeceras de una escritura solo se interpretan cuando fue
		// aceptada: un 405 con Allow amplio marcaría el cliente como
		// escribible mientras el modo ya pasó a solo lectura.
		$this->apply_capabilities( wp_remote_retrieve_headers( $response ) );

		$json = json_decode( $body, true );
		if ( is_array( $json ) && isset( $json['data'] ) && is_array( $json['data'] ) ) {
			$product = self::normalize_product( $json['data'] );
			if ( null !== $product ) {
				return $product;
			}
		}
		return true;
	}

	/**
	 * @return string[] URLs candidatas de la colección.
	 */
	private function candidates() {
		$list = array( $this->collection_url() );
		if ( 0 !== strpos( $this->base_url, 'http' ) ) {
			return $list;
		}
		// Si la URL configurada no termina en la colección, se prueba el
		// prefijo publicado por el gateway Nginx.
		if ( ! preg_match( '#/api/products/?$#', rtrim( $this->base_url, '/' ) ) ) {
			$list[] = rtrim( $this->base_url, '/' ) . '/api/products';
		}
		return array_values( array_unique( $list ) );
	}

	/**
	 * @return string URL de la colección.
	 */
	private function collection_url() {
		if ( null !== $this->collection ) {
			return $this->collection;
		}
		$resolved = get_transient( CPF_RESOLVED_TRANSIENT );
		if ( is_string( $resolved ) && '' !== $resolved ) {
			$this->collection = $resolved;
			return $resolved;
		}
		$this->collection = $this->base_url;
		return $this->base_url;
	}

	/**
	 * @param string $url URL resuelta.
	 * @return void
	 */
	private function remember_collection( $url ) {
		$this->collection = trim( (string) $url );
		set_transient( CPF_RESOLVED_TRANSIENT, $this->collection, HOUR_IN_SECONDS );
	}

	/**
	 * @param int $id Identificador.
	 * @return string
	 */
	private function item_url( $id ) {
		return rtrim( $this->collection_url(), '/' ) . '/' . (int) $id;
	}

	/**
	 * @return string
	 */
	private function cache_key() {
		return 'cpf_catalogo_' . md5( $this->collection_url() );
	}

	/**
	 * @return array|null Catálogo cacheado o null.
	 */
	private function read_cache() {
		$cached = get_transient( $this->cache_key() );
		if ( ! is_array( $cached ) || ! isset( $cached['products'] ) || ! is_array( $cached['products'] ) ) {
			return null;
		}
		$this->format_writable = ! empty( $cached['writable'] );
		$this->mode            = $this->is_effectively_writable() ? 'primary' : 'read_only';
		$this->capabilities_checked = true;
		return $cached['products'];
	}

	/**
	 * Interpreta el catálogo, aplica la confirmación de Flask y lo cachea.
	 *
	 * @param array $catalog Arreglo con products y writable.
	 * @param bool  $force   Ignorar la caché.
	 * @return array|WP_Error
	 */
	private function settle_catalog( $catalog, $force ) {
		$writable = $catalog['writable'];
		if ( null !== $this->explicit_writable ) {
			$writable = $this->explicit_writable;
		} elseif ( ! $writable && $this->confirm_flask_retry() ) {
			// El VIP puede alternar entre Flask y el servicio de consulta.
			// Una segunda lectura idéntica confirma solo lectura; si esta
			// falla, se conserva la primera lectura válida.
			$second = $this->request( 'GET', $this->collection_url() );
			if ( ! is_wp_error( $second ) ) {
				$this->apply_capabilities( wp_remote_retrieve_headers( $second ) );
				$second_catalog = $this->decode_catalog( $second );
				if ( ! is_wp_error( $second_catalog ) ) {
					if ( null !== $this->explicit_writable ) {
						$writable = $this->explicit_writable;
					} else {
						$writable = $second_catalog['writable'];
					}
					$catalog['products'] = $second_catalog['products'];
				}
			}
		}

		$this->format_writable = (bool) $writable;
		$this->mode            = $writable ? 'primary' : 'read_only';
		$this->capabilities_checked = true;

		$ttl = (int) CPF_Config::cache_ttl();
		if ( $ttl > 0 ) {
			// Se reescribe siempre, también con $force: si no, "Actualizar
			// ahora" dejaría el transient viejo sirviéndose a los visitantes.
			set_transient(
				$this->cache_key(),
				array(
					'products' => $catalog['products'],
					'writable' => (bool) $writable,
				),
				$ttl
			);
		} else {
			// En WordPress una expiración de 0 significa "sin expiración",
			// no "sin caché".
			delete_transient( $this->cache_key() );
		}
		return $catalog['products'];
	}

	/**
	 * @return bool
	 */
	private function confirm_flask_retry() {
		return (bool) apply_filters( 'cpf_confirm_flask_retry', true );
	}

	/**
	 * @return bool
	 */
	private function is_effectively_writable() {
		if ( null !== $this->explicit_writable ) {
			return $this->explicit_writable;
		}
		return $this->format_writable;
	}

	/**
	 * Lee el sobre de Flask o la lista directa de .NET.
	 *
	 * @param array $response Respuesta cruda.
	 * @return array|WP_Error Arreglo con products (normalizados) y writable.
	 */
	private function decode_catalog( $response ) {
		$status = (int) wp_remote_retrieve_response_code( $response );
		$body   = (string) wp_remote_retrieve_body( $response );

		$mapped = $this->map_status_error( $status, false, $body );
		if ( is_wp_error( $mapped ) ) {
			return $mapped;
		}

		$json = json_decode( $body, true );
		if ( ! is_array( $json ) ) {
			cpf_log( 'respuesta no JSON', substr( $body, 0, 200 ) );
			return new WP_Error( 'cpf_formato', CPF_Messages::FORMATO );
		}

		$writable = false;
		if ( isset( $json['success'] ) && true === $json['success'] && isset( $json['data'] ) && is_array( $json['data'] ) ) {
			// Contrato Flask: objeto con sobre y snake_case.
			$items    = $json['data'];
			$writable = true;
		} elseif ( $this->is_list( $json ) ) {
			// Contrato .NET: lista directa en camelCase, solo consulta.
			$items = $json;
		} else {
			return new WP_Error( 'cpf_formato', CPF_Messages::FORMATO );
		}

		$products = array();
		foreach ( $items as $item ) {
			$product = self::normalize_product( $item );
			if ( null !== $product ) {
				$products[] = $product;
			}
		}
		return array(
			'products' => $products,
			'writable' => $writable,
		);
	}

	/**
	 * @param array $json Arreglo decodificado.
	 * @return bool
	 */
	private function is_list( $json ) {
		if ( array() === $json ) {
			return true;
		}
		return array_keys( $json ) === range( 0, count( $json ) - 1 );
	}

	/**
	 * Traduce el código HTTP a un WP_Error con mensaje natural.
	 *
	 * @param int    $status  Código HTTP.
	 * @param bool   $writing Si es una escritura.
	 * @param string $body    Cuerpo de la respuesta (solo para depuración).
	 * @return true|WP_Error
	 */
	private function map_status_error( $status, $writing, $body = '' ) {
		if ( $writing && in_array( $status, array( 405, 501 ), true ) ) {
			$this->format_writable = false;
			$this->mode            = 'read_only';
			return new WP_Error( 'cpf_solo_lectura', CPF_Messages::SOLO_LECTURA );
		}
		if ( in_array( $status, array( 409, 412 ), true ) ) {
			return new WP_Error( 'cpf_conflicto', CPF_Messages::CONFLICTO );
		}
		if ( in_array( $status, array( 401, 403 ), true ) ) {
			return new WP_Error( 'cpf_permisos', CPF_Messages::SIN_PERMISOS );
		}
		if ( 404 === $status ) {
			return new WP_Error( 'cpf_no_encontrado', CPF_Messages::NO_ENCONTRADO, array( 'status' => 404 ) );
		}
		if ( in_array( $status, array( 400, 422 ), true ) ) {
			return new WP_Error( 'cpf_datos', CPF_Messages::DATOS_INVALIDOS );
		}
		if ( 429 === $status ) {
			return new WP_Error( 'cpf_limite', CPF_Messages::DEMASIADAS_PETICIONES );
		}
		if ( $status >= 500 || 408 === $status ) {
			cpf_log( 'error del servidor ' . $status, substr( $body, 0, 200 ) );
			if ( $writing ) {
				$this->format_writable = false;
				$this->mode            = 'read_only';
			}
			$this->last_error = new WP_Error( 'cpf_servidor', CPF_Messages::SIN_CONEXION );
			return new WP_Error( 'cpf_servidor', $writing ? CPF_Messages::SIN_CONFIRMAR : CPF_Messages::SIN_CONEXION );
		}
		if ( $status < 200 || $status >= 300 ) {
			cpf_log( 'estado HTTP inesperado ' . $status, $body );
			return new WP_Error( 'cpf_respuesta', CPF_Messages::RESPUESTA_INVALIDA );
		}
		return true;
	}

	/**
	 * Interpreta X-Read-Only o Allow cuando el gateway los expone.
	 *
	 * @param mixed $headers Cabeceras de la respuesta.
	 * @return void
	 */
	private function apply_capabilities( $headers ) {
		$flag = $this->header_value( $headers, 'x-read-only' );
		if ( null !== $flag ) {
			$flag = strtolower( trim( (string) $flag ) );
			if ( in_array( $flag, array( 'true', '1', 'false', '0' ), true ) ) {
				$this->explicit_writable = in_array( $flag, array( 'false', '0' ), true );
				return;
			}
		}

		$allow = $this->header_value( $headers, 'allow' );
		if ( null !== $allow && '' !== trim( (string) $allow ) ) {
			$methods = array_map( 'trim', explode( ',', strtoupper( (string) $allow ) ) );
			if ( in_array( 'GET', $methods, true ) ) {
				$this->explicit_writable = in_array( 'POST', $methods, true );
			}
		}
	}

	/**
	 * Búsqueda de cabecera tolerante a mayúsculas.
	 *
	 * @param mixed  $headers Cabeceras.
	 * @param string $name    Nombre buscado.
	 * @return string|null
	 */
	private function header_value( $headers, $name ) {
		if ( is_object( $headers ) ) {
			if ( method_exists( $headers, 'get' ) ) {
				$value = $headers->get( $name );
				if ( null !== $value ) {
					return is_array( $value ) ? implode( ',', $value ) : (string) $value;
				}
			}
			if ( method_exists( $headers, 'getAll' ) ) {
				$headers = $headers->getAll();
			}
		}
		if ( is_array( $headers ) ) {
			foreach ( $headers as $key => $value ) {
				if ( strtolower( (string) $key ) === strtolower( $name ) ) {
					return is_array( $value ) ? implode( ',', $value ) : (string) $value;
				}
			}
		}
		return null;
	}

	/**
	 * @param array $response Respuesta cruda.
	 * @return bool Si el cuerpo es el health de Flask.
	 */
	private function is_health_payload( $response ) {
		$json = json_decode( (string) wp_remote_retrieve_body( $response ), true );
		// El health de Flask trae 'status' y nunca 'data'. No se restringe a
		// los valores 'online'/'error' para no confundir un estado nuevo con
		// un catálogo mal formado.
		return is_array( $json )
			&& isset( $json['status'] )
			&& is_string( $json['status'] )
			&& ! isset( $json['data'] );
	}

	/**
	 * Construye el cuerpo exacto que acepta Flask.
	 *
	 * @param array $data      Datos de entrada.
	 * @param bool  $with_flag Incluir is_active (true en PUT).
	 * @return array|WP_Error
	 */
	private function build_payload( $data, $with_flag ) {
		$name  = isset( $data['name'] ) ? trim( (string) $data['name'] ) : '';
		$price = isset( $data['price'] ) ? CPF_Money::to_decimal_string( $data['price'] ) : null;
		$stock = isset( $data['stock'] ) ? (int) $data['stock'] : null;

		if ( '' === $name || cpf_strlen( $name ) > 200 || null === $price || null === $stock || $stock < 0 ) {
			return new WP_Error( 'cpf_datos', CPF_Messages::DATOS_INVALIDOS );
		}

		$payload = array(
			'name'        => $name,
			'price'       => $price,
			'stock'       => $stock,
			'description' => isset( $data['description'] ) ? (string) $data['description'] : '',
			'image_url'   => isset( $data['image_url'] ) ? (string) $data['image_url'] : '',
		);

		if ( $with_flag ) {
			$payload['is_active'] = isset( $data['is_active'] ) && ! $data['is_active'] ? 0 : 1;
		}
		return $payload;
	}

	/**
	 * Reduce el health a datos presentables, sin credenciales.
	 *
	 * @param array $json   Cuerpo decodificado.
	 * @param int   $status Código HTTP.
	 * @return array
	 */
	private function sanitize_health( $json, $status ) {
		$db     = isset( $json['database_connection'] ) && is_array( $json['database_connection'] ) ? $json['database_connection'] : array();
		$result = array(
			'status'   => isset( $json['status'] ) ? (string) $json['status'] : 'desconocido',
			'http'     => $status,
			'message'  => isset( $json['message'] ) ? (string) $json['message'] : '',
			'servidor' => isset( $db['server_instance'] ) ? (string) $db['server_instance'] : '',
			'base'     => isset( $db['database_name'] ) ? (string) $db['database_name'] : '',
		);
		return $result;
	}
}

/**
 * Ajustes del plugin.
 */
final class CPF_Config {

	/**
	 * URL del catálogo. Se puede fijar en wp-config.php con
	 * define('CPF_API_URL', 'http://host:90/api/products').
	 *
	 * @return string
	 */
	public static function api_url() {
		if ( defined( 'CPF_API_URL' ) && is_string( CPF_API_URL ) && '' !== CPF_API_URL ) {
			return CPF_API_URL;
		}
		$url = get_option( CPF_OPTION_URL, CPF_DEFAULT_API_URL );
		return is_string( $url ) && '' !== $url ? $url : CPF_DEFAULT_API_URL;
	}

	/**
	 * @return string Símbolo monetario.
	 */
	public static function currency() {
		$currency = get_option( CPF_OPTION_CURRENCY, '$' );
		return is_string( $currency ) && '' !== $currency ? $currency : '$';
	}

	/**
	 * @return int Segundos de caché para las lecturas.
	 */
	public static function cache_ttl() {
		$ttl = (int) get_option( CPF_OPTION_CACHE_TTL, 10 );
		if ( $ttl < 0 ) {
			$ttl = 0;
		}
		return (int) apply_filters( 'cpf_cache_ttl', $ttl );
	}

	/**
	 * Valida la URL configurada.
	 *
	 * @param string $value Valor del formulario.
	 * @return string
	 */
	public static function sanitize_url( $value ) {
		$value = trim( (string) $value );
		$url   = esc_url_raw( $value );
		$parts = wp_parse_url( $url );

		if ( '' === $value ) {
			return CPF_DEFAULT_API_URL;
		}
		if ( empty( $parts['scheme'] ) || ! in_array( strtolower( $parts['scheme'] ), array( 'http', 'https' ), true ) || empty( $parts['host'] ) ) {
			add_settings_error( CPF_OPTION_URL, 'cpf_url_invalida', 'La dirección debe ser una URL HTTP o HTTPS válida.', 'error' );
			return CPF_Config::api_url();
		}
		delete_transient( CPF_RESOLVED_TRANSIENT );
		return $url;
	}
}

/**
 * Shortcodes públicos.
 */
final class CPF_Shortcodes {

	/**
	 * Registra los shortcodes.
	 *
	 * @return void
	 */
	public static function boot() {
		add_shortcode( 'catalogo_productos', array( __CLASS__, 'render_catalog' ) );
		add_shortcode( 'producto_detalle', array( __CLASS__, 'render_detail' ) );
		add_action( 'wp_enqueue_scripts', array( __CLASS__, 'register_assets' ) );
	}

	/**
	 * Registra la hoja de estilos base (se rellena en línea desde el shortcode).
	 *
	 * @return void
	 */
	public static function register_assets() {
		wp_register_style( 'cpf-catalogo', false, array(), CPF_VERSION );
	}

	/**
	 * Shortcode [catalogo_productos].
	 *
	 * Atributos:
	 *   por_pagina (int, 12), buscar ("si"/"no"), columnas (int, 3),
	 *   mostrar_imagen ("si"/"no"), solo_activos ("si"/"no").
	 *
	 * @param array $atts Atributos del shortcode.
	 * @return string HTML.
	 */
	public static function render_catalog( $atts ) {
		$atts = shortcode_atts(
			array(
				'por_pagina'     => 12,
				'buscar'         => 'si',
				'columnas'       => 3,
				'mostrar_imagen' => 'si',
				'solo_activos'   => 'si',
			),
			$atts,
			'catalogo_productos'
		);

		$per_page  = max( 1, min( 60, (int) $atts['por_pagina'] ) );
		$columns   = max( 1, min( 4, (int) $atts['columnas'] ) );
		$show_img  = self::is_yes( $atts['mostrar_imagen'] );
		$show_form = self::is_yes( $atts['buscar'] );
		$only_on   = self::is_yes( $atts['solo_activos'] );

		$client   = CPF_Plugin::client();
		$products = $client->get_products( self::wants_refresh() );

		if ( is_wp_error( $products ) ) {
			return self::error_box( $products->get_error_message() );
		}
		if ( $only_on ) {
			$products = array_values( array_filter( $products, static function ( $p ) { return ! empty( $p['is_active'] ); } ) );
		}

		// phpcs:ignore WordPress.Security.NonceVerification.Recommended -- búsqueda pública de solo lectura.
		$term = isset( $_GET['cpf_q'] ) ? sanitize_text_field( wp_unslash( $_GET['cpf_q'] ) ) : '';
		$products = CPF_Api_Client::filter_products( $products, $term );

		$total  = count( $products );
		$pages  = max( 1, (int) ceil( $total / $per_page ) );
		// phpcs:ignore WordPress.Security.NonceVerification.Recommended -- paginación pública.
		$page   = isset( $_GET['cpf_p'] ) ? max( 1, min( $pages, (int) $_GET['cpf_p'] ) ) : 1;
		$slice  = array_slice( $products, ( $page - 1 ) * $per_page, $per_page );

		self::enqueue_styles( $columns );

		$html  = self::mode_notice( $client );
		$html .= '<div class="cpf-catalogo">';

		if ( $show_form ) {
			// Un formulario GET reemplaza la cadena de consulta de la URL, así
			// que se conservan los parámetros actuales (page_id, p, etc.) como
			// campos ocultos para no perder la página donde vive el shortcode.
			$html .= '<form class="cpf-buscador" method="get" role="search">';
			$html .= self::preserved_query_inputs();
			$html .= '<label class="screen-reader-text" for="cpf-q">Buscar producto</label>';
			$html .= '<input id="cpf-q" type="search" name="cpf_q" value="' . esc_attr( $term ) . '" placeholder="Buscar por nombre, código o descripción…" />';
			$html .= '<button type="submit">Buscar</button>';
			if ( '' !== $term ) {
				$html .= '<a class="cpf-limpiar" href="' . esc_url( remove_query_arg( array( 'cpf_q', 'cpf_p' ) ) ) . '">Limpiar</a>';
			}
			$html .= '</form>';
		}

		$html .= '<p class="cpf-resumen">' . esc_html( sprintf( '%d producto(s) encontrado(s).', $total ) ) . '</p>';

		if ( array() === $slice ) {
			$html .= '<p class="cpf-vacio">No hay productos que coincidan con la búsqueda.</p>';
		} else {
			$html .= '<div class="cpf-grid">';
			foreach ( $slice as $product ) {
				$html .= self::card( $product, $show_img );
			}
			$html .= '</div>';

			if ( $pages > 1 ) {
				$html .= self::pagination( $page, $pages );
			}
		}

		$html .= '</div>';
		return $html;
	}

	/**
	 * Shortcode [producto_detalle id="1"].
	 *
	 * @param array $atts Atributos.
	 * @return string HTML.
	 */
	public static function render_detail( $atts ) {
		$atts = shortcode_atts(
			array(
				'id'           => 0,
				'solo_activos' => 'si',
			),
			$atts,
			'producto_detalle'
		);
		$id   = (int) $atts['id'];
		if ( $id <= 0 ) {
			return self::error_box( 'Indica el atributo id, por ejemplo [producto_detalle id="1"].' );
		}

		$client  = CPF_Plugin::client();
		$product = $client->get_product( $id );
		if ( is_wp_error( $product ) ) {
			return self::error_box( $product->get_error_message() );
		}
		if ( self::is_yes( $atts['solo_activos'] ) && empty( $product['is_active'] ) ) {
			return self::error_box( 'Este producto no está disponible.' );
		}

		self::enqueue_styles( 1 );
		return self::mode_notice( $client ) . '<div class="cpf-detalle">' . self::card( $product, true, true ) . '</div>';
	}

	/* ---------------------------------------------------------------------
	 * Presentación
	 * ------------------------------------------------------------------ */

	/**
	 * @param array $product Producto normalizado.
	 * @param bool  $show_img Mostrar imagen.
	 * @param bool  $detail   Ficha ampliada.
	 * @return string
	 */
	private static function card( $product, $show_img, $detail = false ) {
		$currency = CPF_Config::currency();
		$url      = esc_url( $product['image_url'] );

		$html  = '<article class="cpf-card">';
		if ( $show_img && '' !== $product['image_url'] && '' !== $url ) {
			$html .= '<div class="cpf-imagen"><img src="' . $url . '" alt="' . esc_attr( $product['name'] ) . '" loading="lazy" /></div>';
		}
		$html .= '<div class="cpf-cuerpo">';
		$html .= '<p class="cpf-codigo">' . esc_html( CPF_Api_Client::code( $product['id'] ) ) . '</p>';
		$html .= '<h3 class="cpf-nombre">' . esc_html( $product['name'] ) . '</h3>';
		$html .= '<p class="cpf-precio">' . esc_html( $currency . ' ' . CPF_Money::format( $product['price_cents'] ) ) . '</p>';
		$html .= '<p class="cpf-stock">Existencias: <strong>' . esc_html( (string) $product['stock'] ) . '</strong></p>';

		if ( '' !== $product['description'] ) {
			$text = $detail ? $product['description'] : wp_trim_words( $product['description'], 18, '…' );
			$html .= '<p class="cpf-descripcion">' . esc_html( $text ) . '</p>';
		}
		if ( ! $product['is_active'] ) {
			$html .= '<p class="cpf-inactivo">No disponible</p>';
		}
		$html .= '</div></article>';
		return $html;
	}

	/**
	 * @param int $page  Página actual.
	 * @param int $pages Total de páginas.
	 * @return string
	 */
	private static function pagination( $page, $pages ) {
		$html = '<nav class="cpf-paginacion" aria-label="Paginación del catálogo">';
		for ( $i = 1; $i <= $pages; $i++ ) {
			$active = $i === $page ? ' cpf-actual' : '';
			$html  .= '<a class="' . esc_attr( 'cpf-pagina' . $active ) . '" href="' . esc_url( add_query_arg( 'cpf_p', $i ) ) . '">' . esc_html( (string) $i ) . '</a>';
		}
		$html .= '</nav>';
		return $html;
	}

	/**
	 * Aviso de modo (solo lectura) para los visitantes.
	 *
	 * @param CPF_Api_Client $client Cliente.
	 * @return string
	 */
	private static function mode_notice( $client ) {
		if ( 'read_only' !== $client->get_mode() ) {
			return '';
		}
		return '<p class="cpf-aviso">' . esc_html( CPF_Messages::SOLO_LECTURA ) . '</p>';
	}

	/**
	 * @param string $message Mensaje.
	 * @return string
	 */
	private static function error_box( $message ) {
		return '<div class="cpf-error"><p>' . esc_html( $message ) . '</p></div>';
	}

	/**
	 * @return bool Si se pidió refrescar (solo administradores).
	 */
	private static function wants_refresh() {
		// phpcs:ignore WordPress.Security.NonceVerification.Recommended -- solo acelera una lectura.
		return isset( $_GET['cpf_refresh'] ) && current_user_can( 'manage_options' );
	}

	/**
	 * @param int $columns Columnas del grid.
	 * @return void
	 */
	private static function enqueue_styles( $columns ) {
		// Se registra aquí también por si el shortcode se renderiza antes de
		// wp_enqueue_scripts (bloques, widgets o plantillas headless).
		if ( ! wp_style_is( 'cpf-catalogo', 'registered' ) ) {
			wp_register_style( 'cpf-catalogo', false, array(), CPF_VERSION );
		}
		wp_enqueue_style( 'cpf-catalogo' );
		$columns = max( 1, min( 4, (int) $columns ) );
		$css     = '
.cpf-catalogo{--cpf-borde:#e2e5ea;--cpf-texto:#1f2733;--cpf-suave:#6b7684;font:inherit;color:var(--cpf-texto)}
.cpf-buscador{display:flex;gap:.5rem;flex-wrap:wrap;margin:0 0 1rem}
.cpf-buscador input[type=search]{flex:1 1 16rem;padding:.6rem .75rem;border:1px solid var(--cpf-borde);border-radius:.5rem}
.cpf-buscador button{padding:.6rem 1.1rem;border:0;border-radius:.5rem;background:#1f2733;color:#fff;cursor:pointer}
.cpf-limpiar{align-self:center;color:var(--cpf-suave)}
.cpf-resumen{color:var(--cpf-suave);margin:0 0 1rem}
.cpf-grid{display:grid;gap:1rem;grid-template-columns:repeat(' . $columns . ',minmax(0,1fr))}
.cpf-card{display:flex;flex-direction:column;border:1px solid var(--cpf-borde);border-radius:.75rem;overflow:hidden;background:#fff}
.cpf-imagen{aspect-ratio:4/3;background:#f4f6f8;display:flex;align-items:center;justify-content:center}
.cpf-imagen img{width:100%;height:100%;object-fit:cover;display:block}
.cpf-cuerpo{padding:.9rem 1rem 1.1rem;display:flex;flex-direction:column;gap:.25rem}
.cpf-codigo{margin:0;font-size:.75rem;letter-spacing:.06em;color:var(--cpf-suave);text-transform:uppercase}
.cpf-nombre{margin:.1rem 0 .3rem;font-size:1.05rem;line-height:1.3}
.cpf-precio{margin:0;font-weight:700;font-size:1.15rem}
.cpf-stock,.cpf-descripcion,.cpf-inactivo{margin:0;font-size:.9rem;color:var(--cpf-suave)}
.cpf-inactivo{color:#a3341f;font-weight:600}
.cpf-paginacion{display:flex;gap:.35rem;flex-wrap:wrap;margin:1.5rem 0 0}
.cpf-pagina{padding:.4rem .7rem;border:1px solid var(--cpf-borde);border-radius:.4rem;text-decoration:none;color:inherit}
.cpf-actual{background:#1f2733;color:#fff;border-color:#1f2733}
.cpf-aviso,.cpf-error{border-left:4px solid #d0a215;background:#fdf6e3;padding:.7rem .9rem;border-radius:.35rem;margin:0 0 1rem}
.cpf-error{border-left-color:#a3341f;background:#fdecea}
.cpf-detalle .cpf-card{max-width:34rem}
@media (max-width:782px){.cpf-grid{grid-template-columns:1fr 1fr}}
@media (max-width:520px){.cpf-grid{grid-template-columns:1fr}}
';
		wp_add_inline_style( 'cpf-catalogo', $css );
	}

	/**
	 * @param mixed $value Valor del atributo.
	 * @return bool
	 */
	private static function is_yes( $value ) {
		return in_array( strtolower( trim( (string) $value ) ), array( 'si', 'sí', 'yes', 'true', '1' ), true );
	}

	/**
	 * Campos ocultos que preservan la consulta actual en el formulario GET.
	 *
	 * @return string
	 */
	private static function preserved_query_inputs() {
		$skip = array( 'cpf_q', 'cpf_p', 'cpf_refresh', 'cpf_health', 'action' );
		$html = '';

		foreach ( $_GET as $key => $value ) { // phpcs:ignore WordPress.Security.NonceVerification.Recommended -- solo lectura.
			$key = (string) $key;
			// Los parámetros internos de WordPress no se replican en el formulario.
			if ( in_array( $key, $skip, true ) || 0 === strpos( $key, '_' ) || ! is_scalar( $value ) ) {
				continue;
			}
			$html .= '<input type="hidden" name="' . esc_attr( $key ) . '" value="'
				. esc_attr( sanitize_text_field( wp_unslash( (string) $value ) ) ) . '" />';
		}
		return $html;
	}
}

/**
 * Panel de administración.
 */
final class CPF_Admin {

	/**
	 * @return void
	 */
	public static function boot() {
		add_action( 'admin_menu', array( __CLASS__, 'menu' ) );
		add_action( 'admin_init', array( __CLASS__, 'settings' ) );
		add_action( 'admin_post_cpf_save_product', array( __CLASS__, 'handle_save' ) );
		add_action( 'admin_post_cpf_delete_product', array( __CLASS__, 'handle_delete' ) );
	}

	/**
	 * @return void
	 */
	public static function menu() {
		add_options_page(
			'Catálogo API Flask',
			'Catálogo API',
			'manage_options',
			'cpf-catalogo',
			array( __CLASS__, 'render_page' )
		);
	}

	/**
	 * @return void
	 */
	public static function settings() {
		register_setting(
			'cpf_settings',
			CPF_OPTION_URL,
			array(
				'type'              => 'string',
				'sanitize_callback' => array( 'CPF_Config', 'sanitize_url' ),
				'default'           => CPF_DEFAULT_API_URL,
			)
		);
		register_setting(
			'cpf_settings',
			CPF_OPTION_CURRENCY,
			array(
				'type'              => 'string',
				'sanitize_callback' => 'sanitize_text_field',
				'default'           => '$',
			)
		);
		register_setting(
			'cpf_settings',
			CPF_OPTION_CACHE_TTL,
			array(
				'type'              => 'integer',
				'sanitize_callback' => 'absint',
				'default'           => 10,
			)
		);

		add_settings_section( 'cpf_principal', 'Conexión con la API', static function () {
			echo '<p>Dirección publicada por el gateway (Nginx / IP virtual). El plugin solo habla con esta URL; no conoce las IP privadas de los backends.</p>';
		}, 'cpf-catalogo' );

		add_settings_field(
			CPF_OPTION_URL,
			'URL del catálogo',
			static function () {
				printf(
					'<input type="url" class="regular-text code" name="%1$s" value="%2$s" placeholder="%3$s" />',
					esc_attr( CPF_OPTION_URL ),
					esc_attr( CPF_Config::api_url() ),
					esc_attr( CPF_DEFAULT_API_URL )
				);
			},
			'cpf-catalogo',
			'cpf_principal'
		);

		add_settings_field(
			CPF_OPTION_CURRENCY,
			'Símbolo monetario',
			static function () {
				printf(
					'<input type="text" class="small-text" name="%1$s" value="%2$s" />',
					esc_attr( CPF_OPTION_CURRENCY ),
					esc_attr( CPF_Config::currency() )
				);
			},
			'cpf-catalogo',
			'cpf_principal'
		);

		add_settings_field(
			CPF_OPTION_CACHE_TTL,
			'Caché de lectura (segundos)',
			static function () {
				printf(
					'<input type="number" min="0" max="600" class="small-text" name="%1$s" value="%2$d" /> <span class="description">0 desactiva la caché.</span>',
					esc_attr( CPF_OPTION_CACHE_TTL ),
					(int) CPF_Config::cache_ttl()
				);
			},
			'cpf-catalogo',
			'cpf_principal'
		);
	}

	/* ---------------------------------------------------------------------
	 * Acciones
	 * ------------------------------------------------------------------ */

	/**
	 * Crea o actualiza un producto desde el panel.
	 *
	 * @return void
	 */
	public static function handle_save() {
		if ( ! current_user_can( 'manage_options' ) ) {
			wp_die( esc_html( CPF_Messages::SIN_PERMISOS ), 'Acceso denegado', array( 'response' => 403 ) );
		}
		check_admin_referer( 'cpf_save_product' );

		$id   = isset( $_POST['cpf_id'] ) ? (int) $_POST['cpf_id'] : 0;
		$data = array(
			'name'        => isset( $_POST['cpf_name'] ) ? sanitize_text_field( wp_unslash( $_POST['cpf_name'] ) ) : '',
			'price'       => isset( $_POST['cpf_price'] ) ? sanitize_text_field( wp_unslash( $_POST['cpf_price'] ) ) : '',
			'stock'       => isset( $_POST['cpf_stock'] ) ? sanitize_text_field( wp_unslash( $_POST['cpf_stock'] ) ) : '',
			'description' => isset( $_POST['cpf_description'] ) ? sanitize_textarea_field( wp_unslash( $_POST['cpf_description'] ) ) : '',
			'image_url'   => isset( $_POST['cpf_image_url'] ) ? esc_url_raw( wp_unslash( $_POST['cpf_image_url'] ) ) : '',
			'is_active'   => ! empty( $_POST['cpf_is_active'] ),
		);

		$valid = self::validate( $data );
		if ( is_wp_error( $valid ) ) {
			self::redirect( $valid->get_error_message(), 'error' );
		}

		$client = CPF_Plugin::client();
		$client->flush_cache();

		$result = $id > 0 ? $client->update_product( $id, $data ) : $client->create_product( $data );
		if ( is_wp_error( $result ) ) {
			self::redirect( $result->get_error_message(), 'error' );
		}
		$client->flush_cache();
		self::redirect( 0 === $id ? 'Producto creado correctamente.' : 'Producto actualizado correctamente.', 'success' );
	}

	/**
	 * Elimina un producto desde el panel.
	 *
	 * @return void
	 */
	public static function handle_delete() {
		if ( ! current_user_can( 'manage_options' ) ) {
			wp_die( esc_html( CPF_Messages::SIN_PERMISOS ), 'Acceso denegado', array( 'response' => 403 ) );
		}
		check_admin_referer( 'cpf_delete_product' );

		$id     = isset( $_POST['cpf_id'] ) ? (int) $_POST['cpf_id'] : 0;
		$client = CPF_Plugin::client();
		$result = $client->delete_product( $id );
		if ( is_wp_error( $result ) ) {
			self::redirect( $result->get_error_message(), 'error' );
		}
		$client->flush_cache();
		self::redirect( 'Producto eliminado correctamente.', 'success' );
	}

	/**
	 * @param array $data Datos del formulario.
	 * @return true|WP_Error
	 */
	private static function validate( $data ) {
		if ( '' === trim( (string) $data['name'] ) || cpf_strlen( trim( (string) $data['name'] ) ) > 200 ) {
			return new WP_Error( 'cpf_datos', 'El nombre es obligatorio y admite hasta 200 caracteres.' );
		}
		if ( null === CPF_Money::to_cents( $data['price'] ) ) {
			return new WP_Error( 'cpf_datos', 'El precio debe estar entre 0 y 99999999,99 con máximo 2 decimales.' );
		}
		$stock = filter_var( $data['stock'], FILTER_VALIDATE_INT );
		if ( false === $stock || $stock < 0 ) {
			return new WP_Error( 'cpf_datos', 'Las existencias deben ser un entero mayor o igual a 0.' );
		}
		$image = trim( (string) $data['image_url'] );
		if ( '' !== $image ) {
			$parts = wp_parse_url( $image );
			if ( cpf_strlen( $image ) > 500 || empty( $parts['scheme'] ) || ! in_array( strtolower( $parts['scheme'] ), array( 'http', 'https' ), true ) || empty( $parts['host'] ) ) {
				return new WP_Error( 'cpf_datos', 'La imagen debe ser una URL HTTP o HTTPS de hasta 500 caracteres.' );
			}
		}
		return true;
	}

	/**
	 * @param string $message  Mensaje a mostrar.
	 * @param string $severity success|error.
	 * @return void
	 */
	private static function redirect( $message, $severity ) {
		wp_safe_redirect(
			add_query_arg(
				array(
					'page'      => 'cpf-catalogo',
					'cpf_msg'   => $message,
					'cpf_tipo'  => 'success' === $severity ? 'success' : 'error',
				),
				admin_url( 'options-general.php' )
			)
		);
		exit;
	}

	/* ---------------------------------------------------------------------
	 * Página
	 * ------------------------------------------------------------------ */

	/**
	 * @return void
	 */
	public static function render_page() {
		if ( ! current_user_can( 'manage_options' ) ) {
			return;
		}

		$client   = CPF_Plugin::client();
		$refresh  = isset( $_GET['cpf_refresh'] ); // phpcs:ignore WordPress.Security.NonceVerification.Recommended
		$products = $client->get_products( $refresh );
		$writable = $client->is_writable();

		// phpcs:ignore WordPress.Security.NonceVerification.Recommended
		$edit_id = isset( $_GET['cpf_edit'] ) ? (int) $_GET['cpf_edit'] : 0;
		$editing = null;
		if ( $edit_id > 0 && ! is_wp_error( $products ) ) {
			foreach ( $products as $product ) {
				if ( (int) $product['id'] === $edit_id ) {
					$editing = $product;
					break;
				}
			}
		}

		// phpcs:ignore WordPress.Security.NonceVerification.Recommended
		if ( isset( $_GET['cpf_msg'] ) ) {
			// phpcs:ignore WordPress.Security.NonceVerification.Recommended
			$tipo = isset( $_GET['cpf_tipo'] ) && 'success' === $_GET['cpf_tipo'] ? 'notice-success' : 'notice-error';
			// phpcs:ignore WordPress.Security.NonceVerification.Recommended
			printf(
				'<div class="notice %1$s is-dismissible"><p>%2$s</p></div>',
				esc_attr( $tipo ),
				esc_html( sanitize_text_field( wp_unslash( $_GET['cpf_msg'] ) ) )
			);
		}

		$currency = CPF_Config::currency();
		?>
		<div class="wrap">
			<h1>Catálogo de productos — API Flask</h1>
			<p>
				Modo actual:
				<?php if ( 'primary' === $client->get_mode() ) : ?>
					<strong style="color:#1a7f37">Conectado (lectura y escritura)</strong>
				<?php elseif ( 'read_only' === $client->get_mode() ) : ?>
					<strong style="color:#9a6700">Solo lectura</strong>
				<?php else : ?>
					<strong style="color:#b32d2e">Sin conexión</strong>
				<?php endif; ?>
				&nbsp;|&nbsp; Colección: <code><?php echo esc_html( $client->get_collection_url() ); ?></code>
				&nbsp;|&nbsp; <a href="<?php echo esc_url( add_query_arg( 'cpf_refresh', '1' ) ); ?>">Actualizar ahora</a>
				&nbsp;|&nbsp; <a href="<?php echo esc_url( add_query_arg( 'cpf_health', '1' ) ); ?>">Diagnóstico SQL</a>
			</p>

			<?php
			// El health puede responder 404 mientras el catálogo funciona: es
			// solo una ayuda, nunca la fuente del modo de operación.
			if ( isset( $_GET['cpf_health'] ) ) : // phpcs:ignore WordPress.Security.NonceVerification.Recommended
				$health = $client->check_health();
				?>
				<div class="notice notice-info">
					<?php if ( is_wp_error( $health ) ) : ?>
						<p><?php echo esc_html( $health->get_error_message() ); ?></p>
					<?php else : ?>
						<p>
							<strong>Flask → SQL Server:</strong>
							<?php echo esc_html( $health['status'] ); ?>
							<?php if ( '' !== $health['servidor'] ) : ?>
								(instancia: <?php echo esc_html( $health['servidor'] ); ?>,
								base: <?php echo esc_html( $health['base'] ); ?>)
							<?php endif; ?>
						</p>
						<?php if ( '' !== $health['message'] ) : ?>
							<p><?php echo esc_html( $health['message'] ); ?></p>
						<?php endif; ?>
					<?php endif; ?>
				</div>
			<?php endif; ?>

			<?php if ( is_wp_error( $products ) ) : ?>
				<div class="notice notice-error"><p><?php echo esc_html( $products->get_error_message() ); ?></p></div>
			<?php else : ?>
				<h2>Productos (<?php echo esc_html( (string) count( $products ) ); ?>)</h2>
				<table class="widefat striped">
					<thead>
						<tr>
							<th scope="col">ID</th>
							<th scope="col">Nombre</th>
							<th scope="col">Precio</th>
							<th scope="col">Existencias</th>
							<th scope="col">Activo</th>
							<th scope="col">Acciones</th>
						</tr>
					</thead>
					<tbody>
					<?php if ( array() === $products ) : ?>
						<tr><td colspan="6">No hay productos para mostrar.</td></tr>
					<?php else : ?>
						<?php foreach ( $products as $product ) : ?>
							<tr>
								<td><?php echo esc_html( (string) $product['id'] ); ?></td>
								<td><?php echo esc_html( $product['name'] ); ?></td>
								<td><?php echo esc_html( $currency . ' ' . CPF_Money::format( $product['price_cents'] ) ); ?></td>
								<td><?php echo esc_html( (string) $product['stock'] ); ?></td>
								<td><?php echo $product['is_active'] ? 'Sí' : 'No'; ?></td>
								<td>
									<?php if ( $writable ) : ?>
										<a href="<?php echo esc_url( add_query_arg( array( 'page' => 'cpf-catalogo', 'cpf_edit' => (int) $product['id'] ), admin_url( 'options-general.php' ) ) ); ?>">Editar</a>
										|
										<form method="post" action="<?php echo esc_url( admin_url( 'admin-post.php' ) ); ?>" style="display:inline" onsubmit="return confirm('¿Eliminar este producto?');">
											<?php wp_nonce_field( 'cpf_delete_product' ); ?>
											<input type="hidden" name="action" value="cpf_delete_product" />
											<input type="hidden" name="cpf_id" value="<?php echo esc_attr( (string) $product['id'] ); ?>" />
											<button type="submit" class="button-link" style="color:#b32d2e">Eliminar</button>
										</form>
									<?php else : ?>
										<em>—</em>
									<?php endif; ?>
								</td>
							</tr>
						<?php endforeach; ?>
					<?php endif; ?>
					</tbody>
				</table>
			<?php endif; ?>

			<?php if ( $writable ) : ?>
				<h2><?php echo $editing ? 'Editar producto #' . esc_html( (string) $editing['id'] ) : 'Nuevo producto'; ?></h2>
				<form method="post" action="<?php echo esc_url( admin_url( 'admin-post.php' ) ); ?>">
					<?php wp_nonce_field( 'cpf_save_product' ); ?>
					<input type="hidden" name="action" value="cpf_save_product" />
					<input type="hidden" name="cpf_id" value="<?php echo esc_attr( (string) ( $editing ? $editing['id'] : 0 ) ); ?>" />
					<table class="form-table" role="presentation">
						<tr>
							<th scope="row"><label for="cpf_name">Nombre</label></th>
							<td><input name="cpf_name" id="cpf_name" type="text" class="regular-text" maxlength="200" required value="<?php echo esc_attr( $editing ? $editing['name'] : '' ); ?>" /></td>
						</tr>
						<tr>
							<th scope="row"><label for="cpf_price">Precio</label></th>
							<td><input name="cpf_price" id="cpf_price" type="text" class="small-text" required value="<?php echo esc_attr( $editing ? CPF_Money::from_cents( $editing['price_cents'] ) : '' ); ?>" /> <span class="description">Hasta 2 decimales.</span></td>
						</tr>
						<tr>
							<th scope="row"><label for="cpf_stock">Existencias</label></th>
							<td><input name="cpf_stock" id="cpf_stock" type="number" min="0" step="1" class="small-text" required value="<?php echo esc_attr( (string) ( $editing ? $editing['stock'] : '' ) ); ?>" /></td>
						</tr>
						<tr>
							<th scope="row"><label for="cpf_description">Descripción</label></th>
							<td><textarea name="cpf_description" id="cpf_description" rows="3" class="large-text"><?php echo esc_textarea( $editing ? $editing['description'] : '' ); ?></textarea></td>
						</tr>
						<tr>
							<th scope="row"><label for="cpf_image_url">URL de imagen</label></th>
							<td><input name="cpf_image_url" id="cpf_image_url" type="url" class="regular-text code" value="<?php echo esc_attr( $editing ? $editing['image_url'] : '' ); ?>" /></td>
						</tr>
						<tr>
							<th scope="row">Activo</th>
							<td><label><input name="cpf_is_active" type="checkbox" value="1" <?php checked( true, ! ( $editing && empty( $editing['is_active'] ) ) ); ?> /> Visible en el catálogo</label></td>
						</tr>
					</table>
					<p class="submit">
						<button type="submit" class="button button-primary"><?php echo $editing ? 'Guardar cambios' : 'Crear producto'; ?></button>
						<?php if ( $editing ) : ?>
							<a class="button" href="<?php echo esc_url( add_query_arg( array( 'page' => 'cpf-catalogo' ), admin_url( 'options-general.php' ) ) ); ?>">Cancelar</a>
						<?php endif; ?>
					</p>
				</form>
			<?php else : ?>
				<div class="notice notice-warning"><p><?php echo esc_html( CPF_Messages::SOLO_LECTURA ); ?> Las acciones de creación, edición y eliminación están deshabilitadas.</p></div>
			<?php endif; ?>

			<h2>Ajustes</h2>
			<form method="post" action="options.php">
				<?php
				settings_fields( 'cpf_settings' );
				do_settings_sections( 'cpf-catalogo' );
				submit_button();
				?>
			</form>
		</div>
		<?php
	}
}

/**
 * Proxy REST de solo lectura.
 *
 * Permite consumir el catálogo desde bloques, plantillas headless o el editor
 * sin exponer la API interna al navegador:
 *   GET /wp-json/catalogo/v1/productos
 *   GET /wp-json/catalogo/v1/productos/{id}
 */
final class CPF_Rest {

	/**
	 * @return void
	 */
	public static function boot() {
		add_action( 'rest_api_init', array( __CLASS__, 'routes' ) );
	}

	/**
	 * @return void
	 */
	public static function routes() {
		register_rest_route(
			'catalogo/v1',
			'/productos',
			array(
				'methods'             => WP_REST_Server::READABLE,
				'callback'            => array( __CLASS__, 'list_products' ),
				'permission_callback' => '__return_true',
				'args'                => array(
					'buscar' => array(
						'type'              => 'string',
						'required'          => false,
						'sanitize_callback' => 'sanitize_text_field',
					),
				),
			)
		);

		register_rest_route(
			'catalogo/v1',
			'/productos/(?P<id>\d+)',
			array(
				'methods'             => WP_REST_Server::READABLE,
				'callback'            => array( __CLASS__, 'single_product' ),
				'permission_callback' => '__return_true',
				'args'                => array(
					'id' => array(
						'type'     => 'integer',
						'required' => true,
					),
				),
			)
		);
	}

	/**
	 * @param WP_REST_Request $request Petición.
	 * @return WP_REST_Response|WP_Error
	 */
	public static function list_products( $request ) {
		$client   = CPF_Plugin::client();
		$products = $client->get_products();
		if ( is_wp_error( $products ) ) {
			return new WP_Error( 'cpf_sin_conexion', $products->get_error_message(), array( 'status' => 503 ) );
		}

		$term     = (string) $request->get_param( 'buscar' );
		$products = CPF_Api_Client::filter_products( $products, $term );

		return rest_ensure_response(
			array(
				'count'    => count( $products ),
				'writable' => $client->is_writable(),
				'modo'     => $client->get_mode(),
				'productos' => array_map( array( __CLASS__, 'public_product' ), $products ),
			)
		);
	}

	/**
	 * @param WP_REST_Request $request Petición.
	 * @return WP_REST_Response|WP_Error
	 */
	public static function single_product( $request ) {
		$client  = CPF_Plugin::client();
		$product = $client->get_product( (int) $request['id'] );
		if ( is_wp_error( $product ) ) {
			// Solo "no existe" es un 404; una caída del backend es 503.
			$status = 'cpf_no_encontrado' === $product->get_error_code() ? 404 : 503;
			return new WP_Error( $product->get_error_code(), $product->get_error_message(), array( 'status' => $status ) );
		}
		return rest_ensure_response( self::public_product( $product ) );
	}

	/**
	 * @param array $product Producto normalizado.
	 * @return array
	 */
	private static function public_product( $product ) {
		$product['codigo']    = CPF_Api_Client::code( $product['id'] );
		$product['precio']    = CPF_Money::format( $product['price_cents'] );
		$product['moneda']    = CPF_Config::currency();
		return $product;
	}
}

/**
 * Arranque del plugin.
 */
final class CPF_Plugin {

	/** @var CPF_Api_Client|null */
	private static $client = null;

	/**
	 * @return void
	 */
	public static function boot() {
		add_action( 'plugins_loaded', array( __CLASS__, 'load_textdomain' ) );
		CPF_Shortcodes::boot();
		CPF_Rest::boot();
		if ( is_admin() ) {
			CPF_Admin::boot();
		}
		add_action( 'update_option_' . CPF_OPTION_URL, array( __CLASS__, 'on_settings_change' ) );
		add_action( 'update_option_' . CPF_OPTION_CACHE_TTL, array( __CLASS__, 'on_settings_change' ) );
	}

	/**
	 * @return void
	 */
	public static function load_textdomain() {
		load_plugin_textdomain( 'catalogo-flask-api', false, dirname( plugin_basename( __FILE__ ) ) . '/languages' );
	}

	/**
	 * @return void
	 */
	public static function on_settings_change() {
		delete_transient( CPF_RESOLVED_TRANSIENT );
		if ( null !== self::$client ) {
			self::$client->flush_cache();
		}
	}

	/**
	 * Cliente compartido por petición.
	 *
	 * @return CPF_Api_Client
	 */
	public static function client() {
		if ( null === self::$client ) {
			self::$client = new CPF_Api_Client( CPF_Config::api_url(), 8 );
		}
		return self::$client;
	}
}

CPF_Plugin::boot();
