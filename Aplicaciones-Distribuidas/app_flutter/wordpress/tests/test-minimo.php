<?php
/**
 * Verificación del ejemplo mínimo para functions.php.
 *
 * Uso:  php wordpress/tests/test-minimo.php
 */

$GLOBALS['cpf_transients'] = array();
$GLOBALS['cpf_http']       = array();

class WP_Error {
	private $code;
	private $message;
	public function __construct( $code = '', $message = '' ) {
		$this->code    = $code;
		$this->message = $message;
	}
	public function get_error_code() {
		return $this->code; }
	public function get_error_message() {
		return $this->message; }
}

function is_wp_error( $thing ) {
	return $thing instanceof WP_Error; }
function add_shortcode( ...$args ) {}
function get_transient( $name ) {
	return array_key_exists( $name, $GLOBALS['cpf_transients'] ) ? $GLOBALS['cpf_transients'][ $name ] : false; }
function set_transient( $name, $value, $ttl = 0 ) {
	$GLOBALS['cpf_transients'][ $name ] = $value;
	return true; }
function delete_transient( $name ) {
	unset( $GLOBALS['cpf_transients'][ $name ] );
	return true; }
function shortcode_atts( $pairs, $atts, $shortcode = '' ) {
	return array_merge( $pairs, array_intersect_key( (array) $atts, $pairs ) ); }
function add_query_arg( $key, $value = null ) {
	$base = 'http://sitio.local/catalogo/';
	return is_array( $key ) ? $base : $base . '?' . rawurlencode( $key ) . '=' . rawurlencode( (string) $value ); }
function esc_html( $text ) {
	return htmlspecialchars( (string) $text, ENT_QUOTES, 'UTF-8' ); }
function esc_attr( $text ) {
	return htmlspecialchars( (string) $text, ENT_QUOTES, 'UTF-8' ); }
function esc_url( $url ) {
	return filter_var( (string) $url, FILTER_SANITIZE_URL ); }
function current_user_can( $cap ) {
	return false; }
function wp_json_encode( $data ) {
	return json_encode( $data ); }
function wp_remote_get( $url, $args = array() ) {
	return $GLOBALS['cpf_http']; }
function wp_remote_post( $url, $args = array() ) {
	return $GLOBALS['cpf_http']; }
function wp_remote_retrieve_response_code( $response ) {
	return $response['code']; }
function wp_remote_retrieve_body( $response ) {
	return $response['body']; }

require dirname( __DIR__ ) . '/ejemplo-minimo.php';

$pass = 0;
$fail = 0;
function check( $label, $ok, $detail = '' ) {
	global $pass, $fail;
	if ( $ok ) {
		$pass++;
		echo "  OK   {$label}\n";
		return;
	}
	$fail++;
	echo "  FALLA {$label}" . ( '' === $detail ? '' : " -> {$detail}" ) . "\n";
}

echo "\nEjemplo mínimo\n";

// 1) Contrato Flask con intento de XSS en el nombre.
$GLOBALS['cpf_transients'] = array();
$GLOBALS['cpf_http']       = array(
	'code' => 200,
	'body' => json_encode(
		array(
			'success' => true,
			'count'   => 1,
			'data'    => array(
				array(
					'id'        => 3,
					'name'      => '<script>alert(1)</script>',
					'price'     => 19.99,
					'stock'     => 2,
					'image_url' => 'https://example.com/a.jpg',
				),
			),
		)
	),
);
$html = mi_shortcode_productos( array() );
check( 'renderiza la lista', false !== strpos( $html, 'productos-flask' ) );
check( 'escapa el nombre malicioso', false === strpos( $html, '<script>' ) && false !== strpos( $html, '&lt;script&gt;' ) );
check( 'precio formateado en centavos', false !== strpos( $html, '19,99' ) );
check( 'imagen con esc_url', false !== strpos( $html, 'https://example.com/a.jpg' ) );
check( 'guarda en caché', ! empty( $GLOBALS['cpf_transients']['mi_productos_cache'] ) );

// 2) La caché evita una segunda llamada HTTP.
$GLOBALS['cpf_http'] = array(
	'code' => 500,
	'body' => '',
);
$html = mi_shortcode_productos( array() );
check( 'sirve desde la caché pese a que la API falla', false !== strpos( $html, '19,99' ) );

// 3) Contrato .NET en camelCase.
$GLOBALS['cpf_transients'] = array();
$GLOBALS['cpf_http']       = array(
	'code' => 200,
	'body' => json_encode(
		array(
			array(
				'id'       => 9,
				'name'     => 'Monitor',
				'price'    => 100,
				'stock'    => 1,
				'imageUrl' => 'https://example.com/m.png',
				'isActive' => true,
			),
		)
	),
);
$html = mi_shortcode_productos( array( 'por_pagina' => 1 ) );
check( 'normaliza imageUrl del contrato .NET', false !== strpos( $html, 'https://example.com/m.png' ) );
check( 'nombre .NET renderizado', false !== strpos( $html, 'Monitor' ) );

// 4) Error de red.
$GLOBALS['cpf_transients'] = array();
$GLOBALS['cpf_http']       = new WP_Error( 'http', 'sin red' );
$html = mi_shortcode_productos( array() );
check( 'muestra aviso sin detalles técnicos', false !== strpos( $html, 'aviso' ) && false !== strpos( $html, 'No se pudo conectar' ) );

// 5) La creación exige permisos.
$GLOBALS['cpf_http'] = array(
	'code' => 500,
	'body' => '',
);
check( 'mi_crear_producto bloquea a quien no es administrador', is_wp_error( mi_crear_producto() ) );

echo "\nCorrectas: {$pass} | fallidas: {$fail}\n";
exit( $fail > 0 ? 1 : 0 );
