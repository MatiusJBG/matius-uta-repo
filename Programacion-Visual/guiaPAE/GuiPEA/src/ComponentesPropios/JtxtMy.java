package ComponentesPropios;

import java.awt.Color;
import javax.swing.JTextField;
import javax.swing.border.LineBorder;

public class JtxtMy extends JTextField {

    private ModoValidacion modoActual = ModoValidacion.SOLO_ENTEROS;

    public JtxtMy() {
        this.addKeyListener(new java.awt.event.KeyAdapter() {
            @Override
            public void keyTyped(java.awt.event.KeyEvent evt) {
                validarEntrada(evt);
            }
        });
        this.addFocusListener(new java.awt.event.FocusAdapter() {
            @Override
            public void focusLost(java.awt.event.FocusEvent evt) {
                verificarEntrada();
            }
        });
        this.addKeyListener(new java.awt.event.KeyAdapter() {
            @Override
            public void keyReleased(java.awt.event.KeyEvent evt) {
                verificarEntrada();
            }
        });
    }

    public ModoValidacion getModoActual() {
        return this.modoActual;
    }

    public void setModoActual(ModoValidacion modoActual) {
        this.modoActual = modoActual;
    }

    public Integer getAsInteger() {
        String texto = this.getText().trim();
        if (texto.isEmpty()) {
            return 0;
        }

        return Integer.valueOf(texto);
    }

    public void setAsInteger(Integer dato) {
        this.setText(String.valueOf(dato));
    }

    private void validarEntrada(java.awt.event.KeyEvent evt) {
        char c = evt.getKeyChar();
        String textoActual = this.getText();
        switch (modoActual) {
            case SOLO_ENTEROS -> {
                if (c < '0' || c > '9') {
                    evt.consume();
                }
            }
            case SOLO_DECIMALES -> {
                if ((c < '0' || c > '9') && c != '.') {
                    evt.consume();
                }

                if (c == '.' && textoActual.contains(".")) {
                    evt.consume();
                }
            }

            case SOLO_CADENAS -> {
                if (!Character.isLetter(c) && !Character.isWhitespace(c)) {
                    evt.consume();
                }
            }
            default ->
                throw new AssertionError();
        }
    }

    private void verificarEntrada() {
        String texto = this.getText().trim();

        if (texto.isEmpty()) {
            setBorder(new LineBorder(Color.red));
            return;
        }

        boolean esCorrecto = true;

        switch (modoActual) {
            case SOLO_ENTEROS -> {}
            case SOLO_DECIMALES -> {
                if (texto.equals(".") || texto.endsWith(".")) {
                    esCorrecto = false;
                }
            }
            case SOLO_CADENAS -> {
                esCorrecto = true;
            }
            default ->
                throw new AssertionError();
        }

        if (esCorrecto) {
            setBorder(new LineBorder(Color.green, 2));
        } else {
            setBorder(new LineBorder(Color.red, 2));
        }
    }
}
