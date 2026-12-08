<?php
/**
 * Arnés de verificación del cliente CPF_Api_Client.
 *
 * No forma parte del plugin: simula las funciones de WordPress que necesita
 * la clase para comprobar, sin un WordPress real, que la normalización de los
 * dos contratos, la detección de solo lectura y el cuerpo de las escrituras
 * se comportan como el cliente Flutter original.
 *
 * Uso:  php wordpress/tests/test-client.php
 */

define( 'ABSPATH', __DIR__ );

/* -------------------------------------------------------------------------
 * Stubs mínimos de WordPress
 * ---------------------------------------------------------------------- */

$GLOBALS['cpf_options']    = array();
$GLOBALS['cpf_transients'] = array();
$GLOBALS['cpf_calls']      = array();
$GLOBALS['cpf_transport']  = null;

class WP_Error {
	private $code;
	private $message;
	private $data;
	public function __construct( $code = '', $message = '', $data = null ) {
		$this->code    = $code;
		$this->message = $message;
		$this->data    = $data;
	}
	public function get_error_code() {
		return $this->code; }
	public function get_error_message() {
		return $this->message; }
	public function get_error_data() {
		return $this->data; }
}

function is_wp_error( $thing ) {
	return $thing instanceof WP_Error;
}
function add_action( ...$args ) {}
function add_shortcode( ...$args ) {}
function add_filter( ...$args ) {}
function apply_filters( $tag, $value ) {
	return $value; }
function is_admin() {
	return false; }
function get_option( $name, $default = false ) {
	return array_key_exists( $name, $GLOBALS['cpf_options'] ) ? $GLOBALS['cpf_options'][ $name ] : $default;
}
function get_transient( $name ) {
	return array_key_exists( $name, $GLOBALS['cpf_transients'] ) ? $GLOBALS['cpf_transients'][ $name ] : false;
}
function set_transient( $name, $value, $ttl = 0 ) {
	$GLOBALS['cpf_transients'][ $name ] = $value;
	return true;
}
function delete_transient( $name ) {
	unset( $GLOBALS['cpf_transients'][ $name ] );
	return true;
}
function wp_json_encode( $data ) {
	return json_encode( $data );
}
function untrailingslashit( $value ) {
	return rtrim( $value, '/\\' ); }
function wp_parse_url( $url ) {
	return parse_url( $url ); }
function esc_url_raw( $url ) {
	return $url; }
function wp_remote_request( $url, $args ) {
	$GLOBALS['cpf_calls'][] = array(
		'url'    => $url,
		'method' => $args['method'],
		'body'   => isset( $args['body'] ) ? $args['body'] : null,
	);
	$transport = $GLOBALS['cpf_transport'];
	return call_user_func( $transport, $url, $args );
}
function wp_remote_retrieve_response_code( $response ) {
	return isset( $response['response']['code'] ) ? $response['response']['code'] : 0; }
function wp_remote_retrieve_body( $response ) {
	return isset( $response['body'] ) ? $response['body'] : ''; }
function wp_remote_retrieve_headers( $response ) {
	return isset( $response['headers'] ) ? $response['headers'] : array(); }

if ( ! defined( 'HOUR_IN_SECONDS' ) ) {
	define( 'HOUR_IN_SECONDS', 3600 );
}

require dirname( __DIR__ ) . '/catalogo-flask-api.php';

/* -------------------------------------------------------------------------
 * Utilidades del arnés
 * ---------------------------------------------------------------------- */

$GLOBALS['cpf_pass'] = 0;
$GLOBALS['cpf_fail'] = 0;

function check( $label, $condition, $detail = '' ) {
	if ( $condition ) {
		$GLOBALS['cpf_pass']++;
		echo "  OK   {$label}\n";
		return;
	}
	$GLOBALS['cpf_fail']++;
	echo "  FALLA {$label}" . ( '' !== $detail ? " -> {$detail}" : '' ) . "\n";
}

function same( $label, $expected, $actual ) {
	check( $label, $expected === $actual, 'esperado ' . json_encode( $expected ) . ', recibido ' . json_encode( $actual ) );
}

function reset_state() {
	$GLOBALS['cpf_transients'] = array();
	$GLOBALS['cpf_calls']      = array();
}

function respond( $code, $body, $headers = array() ) {
	return array(
		'response' => array(
			'code'    => $code,
			'message' => '',
		),
		'body'     => $body,
		'headers'  => $headers,
	);
}

function flask_catalog( $items ) {
	return wp_json_encode(
		array(
			'success' => true,
			'count'   => count( $items ),
			'data'    => $items,
		)
	);
}

$flask_item = array(
	'id'          => 7,
	'name'        => 'Disco SSD',
	'price'       => 19.99,
	'stock'       => 4,
	'description' => null,
	'image_url'   => 'https://example.com/ssd.jpg',
	'is_active'   => true,
);

$dotnet_item = array(
	'id'        => 7,
	'name'      => 'Disco SSD',
	'price'     => 12.50,
	'stock'     => 3,
	'imageUrl'  => 'https://example.com/dotnet.jpg',
	'isActive'  => false,
);

/* -------------------------------------------------------------------------
 * 1. Contrato Flask: sobre success/data en snake_case
 * ---------------------------------------------------------------------- */
echo "\n1) Contrato Flask\n";
reset_state();
$GLOBALS['cpf_transport'] = function ( $url ) use ( $flask_item ) {
	return respond( 200, flask_catalog( array( $flask_item ) ) );
};
$client   = new CPF_Api_Client( 'http://10.63.141.200:90/api/products' );
$products = $client->get_products();
check( 'devuelve una lista y no un WP_Error', ! is_wp_error( $products ) );
same( 'modo primary (Flask permite escritura)', 'primary', $client->get_mode() );
check( 'is_writable() verdadero', $client->is_writable() );
same( 'nombre normalizado', 'Disco SSD', $products[0]['name'] );
same( 'precio en centavos (sin error de coma flotante)', 1999, $products[0]['price_cents'] );
same( 'price_cents formateado', '19,99', CPF_Money::format( $products[0]['price_cents'] ) );
same( 'descripcion nula convertida a cadena vacía', '', $products[0]['description'] );
same( 'image_url en snake_case', 'https://example.com/ssd.jpg', $products[0]['image_url'] );
same( 'código derivado', 'PRD-0007', CPF_Api_Client::code( $products[0]['id'] ) );
same( 'una sola petición GET', 1, count( $GLOBALS['cpf_calls'] ) );
same( 'verbo usado', 'GET', $GLOBALS['cpf_calls'][0]['method'] );

/* -------------------------------------------------------------------------
 * 2. Contrato .NET: lista directa en camelCase y solo lectura
 * ---------------------------------------------------------------------- */
echo "\n2) Contrato .NET (solo lectura)\n";
reset_state();
$GLOBALS['cpf_transport'] = function () use ( $dotnet_item ) {
	return respond( 200, wp_json_encode( array( $dotnet_item ) ) );
};
$client   = new CPF_Api_Client( 'http://10.63.141.200:90/api/products' );
$products = $client->get_products();
check( 'catálogo leído', ! is_wp_error( $products ) );
same( 'modo read_only', 'read_only', $client->get_mode() );
check( 'is_writable() falso', ! $client->is_writable() );
same( 'imageUrl normalizado a image_url', 'https://example.com/dotnet.jpg', $products[0]['image_url'] );
same( 'isActive normalizado a is_active', false, $products[0]['is_active'] );
same( 'dos GET: confirmación de Flask', 2, count( $GLOBALS['cpf_calls'] ) );

echo "\n2b) .NET una vez y Flask después -> primary\n";
reset_state();
$sequence = 0;
$GLOBALS['cpf_transport'] = function () use ( &$sequence, $dotnet_item, $flask_item ) {
	$sequence++;
	return 1 === $sequence ? respond( 200, wp_json_encode( array( $dotnet_item ) ) ) : respond( 200, flask_catalog( array( $flask_item ) ) );
};
$client = new CPF_Api_Client( 'http://10.63.141.200:90/api/products' );
$client->get_products();
same( 'la segunda lectura recupera la escritura', 'primary', $client->get_mode() );

echo "\n2c) .NET y luego fallo secundario -> conserva la primera lectura\n";
reset_state();
$sequence = 0;
$GLOBALS['cpf_transport'] = function () use ( &$sequence, $dotnet_item ) {
	$sequence++;
	return 1 === $sequence ? respond( 200, wp_json_encode( array( $dotnet_item ) ) ) : respond( 503, '{"error":"sql"}' );
};
$client   = new CPF_Api_Client( 'http://10.63.141.200:90/api/products' );
$products = $client->get_products();
same( 'conserva el producto de la primera lectura', 1, count( $products ) );
same( 'permanece en solo lectura', 'read_only', $client->get_mode() );

/* -------------------------------------------------------------------------
 * 3. Cabecera explícita X-Read-Only
 * ---------------------------------------------------------------------- */
echo "\n3) Cabecera X-Read-Only\n";
reset_state();
$GLOBALS['cpf_transport'] = function () use ( $flask_item ) {
	return respond( 200, flask_catalog( array( $flask_item ) ), array( 'X-Read-Only' => 'false' ) );
};
$client = new CPF_Api_Client( 'http://10.63.141.200:90/api/products' );
$client->get_products();
same( 'x-read-only:false mantiene primary', 'primary', $client->get_mode() );
same( 'sin segunda lectura', 1, count( $GLOBALS['cpf_calls'] ) );

reset_state();
$GLOBALS['cpf_transport'] = function () use ( $flask_item ) {
	return respond( 200, flask_catalog( array( $flask_item ) ), array( 'X-Read-Only' => 'true' ) );
};
$client = new CPF_Api_Client( 'http://10.63.141.200:90/api/products' );
$client->get_products();
same( 'x-read-only:true fuerza read_only', 'read_only', $client->get_mode() );

/* -------------------------------------------------------------------------
 * 4. Resolución del prefijo del proxy (health o 404)
 * ---------------------------------------------------------------------- */
echo "\n4) Resolución de la URL de la colección\n";
reset_state();
$GLOBALS['cpf_transport'] = function ( $url ) use ( $flask_item ) {
	if ( '/productos/' === parse_url( $url, PHP_URL_PATH ) ) {
		return respond( 200, '{"status":"online","message":"ok"}' );
	}
	return respond( 200, flask_catalog( array( $flask_item ) ) );
};
$client   = new CPF_Api_Client( 'http://10.63.141.200:90/productos/' );
$products = $client->get_products();
check( 'resuelve la colección', ! is_wp_error( $products ) && 1 === count( $products ) );
same( 'segunda llamada a /productos/api/products', 'http://10.63.141.200:90/productos/api/products', end( $GLOBALS['cpf_calls'] )['url'] );
same( 'URL resuelta, sin repetir la raíz', 'http://10.63.141.200:90/productos/api/products', $client->get_collection_url() );

/* -------------------------------------------------------------------------
 * 5. Caché de lectura
 * ---------------------------------------------------------------------- */
echo "\n5) Caché de lectura\n";
reset_state();
$GLOBALS['cpf_transport'] = function () use ( $flask_item ) {
	return respond( 200, flask_catalog( array( $flask_item ) ) );
};
$client = new CPF_Api_Client( 'http://10.63.141.200:90/api/products' );
$client->get_products();
$client->get_products();
same( 'segunda lectura servida desde caché', 1, count( $GLOBALS['cpf_calls'] ) );
$client->get_products( true );
same( 'force ignora la caché', 2, count( $GLOBALS['cpf_calls'] ) );

/* -------------------------------------------------------------------------
 * 6. Escrituras: cuerpo exacto del contrato
 * ---------------------------------------------------------------------- */
echo "\n6) Escrituras\n";
reset_state();
$GLOBALS['cpf_transport'] = function ( $url, $args ) use ( $flask_item ) {
	if ( 'GET' === $args['method'] ) {
		return respond( 200, flask_catalog( array( $flask_item ) ) );
	}
	if ( 'POST' === $args['method'] ) {
		return respond( 201, wp_json_encode( array( 'success' => true, 'data' => array_merge( $flask_item, array( 'id' => 8 ) ) ) ) );
	}
	if ( 'PUT' === $args['method'] ) {
		return respond( 200, wp_json_encode( array( 'success' => true, 'data' => $flask_item ) ) );
	}
	return respond( 200, '{"success":true}' );
};
$client = new CPF_Api_Client( 'http://10.63.141.200:90/api/products' );
$client->get_products();

$created = $client->create_product(
	array(
		'name'        => 'Teclado',
		'price'       => '25,50',
		'stock'       => '3',
		'description' => 'Mecánico',
		'image_url'   => 'https://example.com/k.jpg',
	)
);
check( 'POST confirmado', ! is_wp_error( $created ) );
$post = null;
foreach ( $GLOBALS['cpf_calls'] as $call ) {
	if ( 'POST' === $call['method'] ) {
		$post = json_decode( $call['body'], true );
	}
}
check( 'cuerpo POST enviado', is_array( $post ) );
same( 'name exacto', 'Teclado', $post['name'] );
same( 'price decimal con punto', '25.50', $post['price'] );
same( 'price es cadena como en Flutter', true, is_string( $post['price'] ) );
same( 'stock entero', 3, $post['stock'] );
check( 'POST no envía is_active', ! array_key_exists( 'is_active', $post ) );
check( 'no se envía Version', ! array_key_exists( 'Version', $post ) );

$updated = $client->update_product(
	7,
	array(
		'name'        => 'Teclado',
		'price'       => '25,50',
		'stock'       => 3,
		'description' => '',
		'image_url'   => '',
		'is_active'   => false,
	)
);
check( 'PUT confirmado', ! is_wp_error( $updated ) );
$put = null;
foreach ( $GLOBALS['cpf_calls'] as $call ) {
	if ( 'PUT' === $call['method'] ) {
		$put = json_decode( $call['body'], true );
	}
}
same( 'PUT incluye is_active 0', 0, $put['is_active'] );
same( 'PUT apunta al recurso', 'http://10.63.141.200:90/api/products/7', $GLOBALS['cpf_calls'][ count( $GLOBALS['cpf_calls'] ) - 1 ]['url'] );

$deleted = $client->delete_product( 7 );
same( 'DELETE confirmado con 2xx y success', true, $deleted );

echo "\n6b) Rechazos\n";
reset_state();
$GLOBALS['cpf_transport'] = function ( $url, $args ) use ( $flask_item ) {
	if ( 'GET' === $args['method'] ) {
		return respond( 200, flask_catalog( array( $flask_item ) ) );
	}
	return respond( 409, '{"success":false,"error":"conflict"}' );
};
$client = new CPF_Api_Client( 'http://10.63.141.200:90/api/products' );
$client->get_products();
$result = $client->update_product( 7, array( 'name' => 'X', 'price' => '1.00', 'stock' => 1 ) );
check( '409 devuelve WP_Error', is_wp_error( $result ) );
same( 'mensaje de conflicto natural', CPF_Messages::CONFLICTO, $result->get_error_message() );

reset_state();
$GLOBALS['cpf_transport'] = function ( $url, $args ) use ( $flask_item ) {
	if ( 'GET' === $args['method'] ) {
		return respond( 200, flask_catalog( array( $flask_item ) ) );
	}
	return respond( 503, '{"error":"SQLSTATE[28000] Login failed for user sa"}' );
};
$client = new CPF_Api_Client( 'http://10.63.141.200:90/api/products' );
$client->get_products();
$result = $client->create_product( array( 'name' => 'X', 'price' => '1.00', 'stock' => 1 ) );
check( 'fallo de escritura no confirmado', is_wp_error( $result ) );
same( 'mensaje sin detalles SQL', CPF_Messages::SIN_CONFIRMAR, $result->get_error_message() );
same( 'pasa a solo lectura tras la caída', 'read_only', $client->get_mode() );
$intentos = 0;
foreach ( $GLOBALS['cpf_calls'] as $call ) {
	if ( 'POST' === $call['method'] ) {
		$intentos++;
	}
}
same( 'no reintenta la escritura', 1, $intentos );

echo "\n6c) Escritura bloqueada en solo lectura\n";
reset_state();
$GLOBALS['cpf_transport'] = function () use ( $dotnet_item ) {
	return respond( 200, wp_json_encode( array( $dotnet_item ) ) );
};
$client = new CPF_Api_Client( 'http://10.63.141.200:90/api/products' );
$client->get_products();
$calls_before = count( $GLOBALS['cpf_calls'] );
$result       = $client->delete_product( 7 );
check( 'DELETE bloqueado', is_wp_error( $result ) );
same( 'mensaje de solo lectura', CPF_Messages::SOLO_LECTURA, $result->get_error_message() );
same( 'no se envía la petición de escritura', $calls_before, count( $GLOBALS['cpf_calls'] ) );

/* -------------------------------------------------------------------------
 * 7. Validación de entrada
 * ---------------------------------------------------------------------- */
echo "\n7) Validación\n";
$client = new CPF_Api_Client( 'http://10.63.141.200:90/api/products' );
check( 'precio vacío rechazado', is_wp_error( $client->create_product( array( 'name' => 'X', 'price' => '', 'stock' => 1 ) ) ) );
check( 'precio con 3 decimales rechazado', is_wp_error( $client->create_product( array( 'name' => 'X', 'price' => '1.234', 'stock' => 1 ) ) ) );
check( 'stock negativo rechazado', is_wp_error( $client->create_product( array( 'name' => 'X', 'price' => '1.00', 'stock' => -1 ) ) ) );
check( 'nombre vacío rechazado', is_wp_error( $client->create_product( array( 'name' => '  ', 'price' => '1.00', 'stock' => 1 ) ) ) );
same( 'precio con coma convertido a punto', '1.50', CPF_Money::to_decimal_string( '1,5' ) );

/* -------------------------------------------------------------------------
 * 8. Errores y casos límite del catálogo
 * ---------------------------------------------------------------------- */
echo "\n8) Errores del catálogo\n";
reset_state();
$GLOBALS['cpf_transport'] = function () {
	return respond( 200, '{"success":true,"count":0,"data":[]}' );
};
$client   = new CPF_Api_Client( 'http://10.63.141.200:90/api/products' );
$products = $client->get_products();
same( 'catálogo Flask vacío devuelve 0', 0, count( $products ) );
same( 'sigue siendo escribible', 'primary', $client->get_mode() );

reset_state();
$GLOBALS['cpf_transport'] = function () {
	return respond( 200, '{"success":false,"error":"algo"}' );
};
$client = new CPF_Api_Client( 'http://10.63.141.200:90/api/products' );
check( 'sobre sin data es error de formato', is_wp_error( $client->get_products() ) );
same( 'sin conexión tras un sobre inválido', 'offline', $client->get_mode() );

reset_state();
$GLOBALS['cpf_transport'] = function () {
	return respond( 500, '{"error":"SQLSTATE[08001] no se pudo conectar"}' );
};
$client = new CPF_Api_Client( 'http://10.63.141.200:90/api/products' );
$error  = $client->get_products();
same( '500 devuelve mensaje no técnico', CPF_Messages::SIN_CONEXION, $error->get_error_message() );
same( 'modo offline', 'offline', $client->get_mode() );

/* -------------------------------------------------------------------------
 * 9. Búsqueda local
 * ---------------------------------------------------------------------- */
echo "\n9) Búsqueda local\n";
$lista = array(
	array( 'id' => 1, 'name' => 'Disco SSD', 'description' => 'rápido', 'price_cents' => 100, 'stock' => 1, 'image_url' => '', 'is_active' => true, 'price' => 1.0 ),
	array( 'id' => 2, 'name' => 'Teclado', 'description' => 'mecánico', 'price_cents' => 200, 'stock' => 1, 'image_url' => '', 'is_active' => true, 'price' => 2.0 ),
);
same( 'busca por código PRD-0002', 1, count( CPF_Api_Client::filter_products( $lista, 'prd-0002' ) ) );
same( 'busca por nombre sin distinguir mayúsculas', 1, count( CPF_Api_Client::filter_products( $lista, 'DISCO' ) ) );
same( 'busca por descripción', 1, count( CPF_Api_Client::filter_products( $lista, 'mecánico' ) ) );
same( 'término vacío devuelve todo', 2, count( CPF_Api_Client::filter_products( $lista, '' ) ) );

/* -------------------------------------------------------------------------
 * 10. Escritura sin lectura previa: el flujo real del panel
 *     (regresión: write() usaba $this->collection como bandera y
 *      collection_url() ya la había asignado antes de sondear el backend)
 * ---------------------------------------------------------------------- */
echo "\n10) Escritura sin lectura previa\n";
reset_state();
$GLOBALS['cpf_transport'] = function ( $url, $args ) use ( $flask_item ) {
	if ( 'GET' === $args['method'] ) {
		return respond( 200, flask_catalog( array( $flask_item ) ) );
	}
	if ( 'POST' === $args['method'] ) {
		return respond( 201, wp_json_encode( array( 'success' => true, 'data' => array_merge( $flask_item, array( 'id' => 8 ) ) ) ) );
	}
	if ( 'PUT' === $args['method'] ) {
		return respond( 200, wp_json_encode( array( 'success' => true, 'data' => $flask_item ) ) );
	}
	return respond( 200, '{"success":true}' );
};

$client  = new CPF_Api_Client( 'http://10.63.141.200:90/api/products' );
$creado  = $client->create_product( array( 'name' => 'Teclado', 'price' => '25.50', 'stock' => 2 ) );
check( 'create_product funciona sin get_products() previo', ! is_wp_error( $creado ) );
same( 'sondeó el backend con GET antes de escribir', 'GET', $GLOBALS['cpf_calls'][0]['method'] );
same( 'el POST llegó a la API', 'POST', $GLOBALS['cpf_calls'][1]['method'] );

reset_state();
$client = new CPF_Api_Client( 'http://10.63.141.200:90/api/products' );
check( 'update_product sin lectura previa', ! is_wp_error( $client->update_product( 7, array( 'name' => 'X', 'price' => '1.00', 'stock' => 1 ) ) ) );

reset_state();
$client = new CPF_Api_Client( 'http://10.63.141.200:90/api/products' );
same( 'delete_product sin lectura previa', true, $client->delete_product( 7 ) );

echo "\n10b) POST contra una colección no publicada\n";
reset_state();
$GLOBALS['cpf_transport'] = function ( $url, $args ) use ( $flask_item ) {
	if ( 'GET' === $args['method'] ) {
		return respond( 200, flask_catalog( array( $flask_item ) ) );
	}
	return respond( 404, '{"success":false,"message":"no existe"}' );
};
$client = new CPF_Api_Client( 'http://10.63.141.200:90/api/products' );
$result = $client->create_product( array( 'name' => 'X', 'price' => '1.00', 'stock' => 1 ) );
check( '404 en POST usa el mensaje de colección', is_wp_error( $result ) && CPF_Messages::COLECCION_NO_ENCONTRADA === $result->get_error_message() );

/* -------------------------------------------------------------------------
 * 11. Caché: TTL 0 y refresco forzado
 * ---------------------------------------------------------------------- */
echo "\n11) Caché: TTL 0 y refresco forzado\n";
reset_state();
$GLOBALS['cpf_options'][ CPF_OPTION_CACHE_TTL ] = 0;
$GLOBALS['cpf_transport'] = function () use ( $flask_item ) {
	return respond( 200, flask_catalog( array( $flask_item ) ) );
};
$client = new CPF_Api_Client( 'http://10.63.141.200:90/api/products' );
$client->get_products();
$claves = array_filter( array_keys( $GLOBALS['cpf_transients'] ), static function ( $k ) {
	return 0 === strpos( $k, 'cpf_catalogo_' );
} );
same( 'TTL 0 no deja caché permanente', 0, count( $claves ) );
$client->get_products();
same( 'TTL 0 vuelve a consultar la API', 2, count( $GLOBALS['cpf_calls'] ) );

reset_state();
unset( $GLOBALS['cpf_options'][ CPF_OPTION_CACHE_TTL ] ); // vuelve al valor por defecto (10 s)
$version = 1;
$GLOBALS['cpf_transport'] = function () use ( $flask_item, &$version ) {
	$item          = $flask_item;
	$item['name']  = 'Versión ' . $version;
	return respond( 200, flask_catalog( array( $item ) ) );
};
$client = new CPF_Api_Client( 'http://10.63.141.200:90/api/products' );
$client->get_products();
$claves = array_filter( array_keys( $GLOBALS['cpf_transients'] ), static function ( $k ) {
	return 0 === strpos( $k, 'cpf_catalogo_' );
} );
same( 'con TTL 10 sí se guarda en caché', 1, count( $claves ) );

$version  = 2;
$products = $client->get_products( true );
same( 'force devuelve el dato nuevo', 'Versión 2', $products[0]['name'] );
$clave    = array_values( $claves )[0];
same( 'force reescribe el transient para los visitantes', 'Versión 2', $GLOBALS['cpf_transients'][ $clave ]['products'][0]['name'] );

/* ------------------------------------------------------------------------- */
echo "\n==================================================\n";
echo 'Pruebas correctas: ' . $GLOBALS['cpf_pass'] . ' | fallidas: ' . $GLOBALS['cpf_fail'] . "\n";
echo "==================================================\n";
exit( $GLOBALS['cpf_fail'] > 0 ? 1 : 0 );
