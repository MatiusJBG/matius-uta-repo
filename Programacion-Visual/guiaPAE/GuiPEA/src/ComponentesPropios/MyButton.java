package ComponentesPropios;

import java.awt.Color;
import javax.swing.JButton;

public class MyButton extends JButton {

    private final Color colorHover = new Color(41, 128, 185); // Tu color azul

    public MyButton() {

        this.addMouseListener(new java.awt.event.MouseAdapter() {

            @Override
            public void mouseEntered(java.awt.event.MouseEvent evt) {
                setOpaque(true); 
                setContentAreaFilled(true);
                setBackground(colorHover); 
            }

            @Override
            public void mouseExited(java.awt.event.MouseEvent evt) {
                setBackground(null); 
                setOpaque(false);    
            }

        });
    }
}
