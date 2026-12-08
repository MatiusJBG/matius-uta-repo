<?php
/**
 * Ejemplo mínimo: consumo de la API Flask desde un tema de WordPress.
 *
 * Pega este bloque al final de functions.php del tema activo (o conviértelo
 * en un plugin propio). Publica el catálogo con el shortcode:
 *
 *     [productos_flask]
 *     [productos_flask por_pagina="6"]
 *
 * Para la versión completa (panel de administración, CRUD con nonce, proxy
 * REST, caché con transients y detección de solo lectura) usa
 * catalogo-flask-api.php.
 */

define( 'MI_API_PRODUCTOS', 'http://10.63.141.200:90/api/products' );

/**
 * Lee el catálogo normalizando los dos contratos que publica la IP virtual:
 * Flask ({success, data} en snake_case) y el servicio .NET (lista en camelCase).
 *
 * @return array|WP_Error Lista de productos o error.
 */
function mi_leer_productos() {
	$response = wp_remote_get(
		MI_API_PRODUCTOS,
		array(
			'timeout'     => 8,
			'redirection' => 0, // Nunca seguir redirecciones.
			'headers'     => array( 'Accept' => 'application/json' ),
		)
	);

	if ( is_wp_error( $response ) ) {
		return new WP_Error( 'sin_conexion', 'No se pudo conectar con el servidor del catálogo.' );
	}

	$status = wp_remote_retrieve_response_code( $response );
	if ( $status < 200 || $status >= 300 ) {
		return new WP_Error( 'http', 'El servidor del catálogo no está disponible.' );
	}

	$json = json_decode( wp_remote_retrieve_body( $response ), true );

	if ( is_array( $json ) && isset( $json['success'], $json['data'] ) && true === $json['success'] ) {
		$items = $json['data'];            // Flask: permite escritura.
	} elseif ( is_array( $json ) ) {
		$items = $json;                    // .NET: solo consulta.
	} else {
		return new WP_Error( 'formato', 'La respuesta del catálogo no tiene el formato esperado.' );
	}

	$productos = array();
	foreach ( $items as $item ) {
		if ( ! is_array( $item ) ) {
			continue;
		}
		$precio          = isset( $item['price'] ) ? (float) $item['price'] : 0.0;
		$productos[] = array(
			'id'          => (int) ( isset( $item['id'] ) ? $item['id'] : 0 ),
			'name'        => (string) ( isset( $item['name'] ) ? $item['name'] : '' ),
			'price_cents' => (int) round( $precio * 100 ),
			'stock'       => (int) ( isset( $item['stock'] ) ? $item['stock'] : 0 ),
			// Flask usa image_url; .NET usa imageUrl.
			'image_url'   => (string) ( isset( $item['image_url'] ) ? $item['image_url'] : ( isset( $item['imageUrl'] ) ? $item['imageUrl'] : '' ) ),
		);
	}
	return $productos;
}

/**
 * Shortcode [productos_flask por_pagina="12"].
 *
 * @param array $atts Atributos del shortcode.
 * @return string HTML seguro.
 */
function mi_shortcode_productos( $atts ) {
	$atts = shortcode_atts( array( 'por_pagina' => 12 ), $atts, 'productos_flask' );

	// Caché corta para no golpear la API en cada visita (10 segundos).
	$clave     = 'mi_productos_cache';
	$productos = get_transient( $clave );

	if ( false === $productos ) {
		$productos = mi_leer_productos();
		if ( ! is_wp_error( $productos ) ) {
			set_transient( $clave, $productos, 10 );
		}
	}

	if ( is_wp_error( $productos ) ) {
		return '<p class="aviso">' . esc_html( $productos->get_error_message() ) . '</p>';
	}

	$por_pagina = max( 1, min( 60, (int) $atts['por_pagina'] ) );
	$pagina     = isset( $_GET['pag'] ) ? max( 1, (int) $_GET['pag'] ) : 1;
	$visibles   = array_slice( $productos, ( $pagina - 1 ) * $por_pagina, $por_pagina );

	$html = '<ul class="productos-flask">';
	foreach ( $visibles as $producto ) {
		$precio = '$' . number_format( intdiv( $producto['price_cents'], 100 ), 0, ',', '.' )
			. ',' . str_pad( (string) ( $producto['price_cents'] % 100 ), 2, '0', STR_PAD_LEFT );

		$html .= '<li>';
		if ( '' !== $producto['image_url'] ) {
			$html .= '<img src="' . esc_url( $producto['image_url'] ) . '" alt="' . esc_attr( $producto['name'] ) . '" loading="lazy" />';
		}
		$html .= '<strong>' . esc_html( $producto['name'] ) . '</strong> — ' . esc_html( $precio );
		$html .= ' <small>(' . esc_html( (string) $producto['stock'] ) . ' disponibles)</small>';
		$html .= '</li>';
	}
	$html .= '</ul>';

	// Paginación.
	$paginas = max( 1, (int) ceil( count( $productos ) / $por_pagina ) );
	if ( $paginas > 1 ) {
		$html .= '<p class="paginacion">';
		for ( $i = 1; $i <= $paginas; $i++ ) {
			$html .= '<a href="' . esc_url( add_query_arg( 'pag', $i ) ) . '">' . esc_html( (string) $i ) . '</a> ';
		}
		$html .= '</p>';
	}
	return $html;
}
add_shortcode( 'productos_flask', 'mi_shortcode_productos' );

/**
 * CREAR un producto (POST). Solo para usuarios con permiso: nunca lo expongas
 * a visitantes anónimos. La API no pide token, así que el control de acceso
 * debe estar aquí.
 *
 * @return array|WP_Error
 */
function mi_crear_producto() {
	if ( ! current_user_can( 'manage_options' ) ) {
		return new WP_Error( 'permiso', 'No autorizado.' );
	}

	$response = wp_remote_post(
		MI_API_PRODUCTOS,
		array(
			'timeout'     => 8,
			'redirection' => 0,
			'headers'     => array(
				'Accept'       => 'application/json',
				'Content-Type' => 'application/json; charset=utf-8',
			),
			// Flask exige name, price y stock; price como decimal y jamás envía Version.
			'body'        => wp_json_encode(
				array(
					'name'        => 'Producto de ejemplo',
					'price'       => '19.99',
					'stock'       => 5,
					'description' => 'Creado desde WordPress',
					'image_url'   => '',
				)
			),
		)
	);

	if ( is_wp_error( $response ) ) {
		return $response;
	}
	if ( wp_remote_retrieve_response_code( $response ) !== 201 ) {
		return new WP_Error( 'api', 'La API no confirmó la creación.' );
	}

	delete_transient( 'mi_productos_cache' ); // El catálogo cambió.
	return json_decode( wp_remote_retrieve_body( $response ), true );
}

/*
 * EDITAR:      wp_remote_request( MI_API_PRODUCTOS . '/7', array( 'method' => 'PUT', ... ) )
 *              con los mismos campos más 'is_active' => 1.
 * ELIMINAR:    wp_remote_request( MI_API_PRODUCTOS . '/7', array( 'method' => 'DELETE', ... ) )
 * NO CONSULTAR: http://10.63.141.249:5000 ni la base de datos: solo la IP virtual.
 */
