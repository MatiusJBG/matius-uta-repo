namespace WinFormsAppTest
{
    partial class Form1
    {
        /// <summary>
        ///  Required designer variable.
        /// </summary>
        private System.ComponentModel.IContainer components = null;

        /// <summary>
        ///  Clean up any resources being used.
        /// </summary>
        /// <param name="disposing">true if managed resources should be disposed; otherwise, false.</param>
        protected override void Dispose(bool disposing)
        {
            if (disposing && (components != null))
            {
                components.Dispose();
            }
            base.Dispose(disposing);
        }

        #region Windows Form Designer generated code

        /// <summary>
        ///  Required method for Designer support - do not modify
        ///  the contents of this method with the code editor.
        /// </summary>
        private void InitializeComponent()
        {
            buttonMessageBox = new Button();
            SuspendLayout();
            // 
            // buttonMessageBox
            // 
            buttonMessageBox.BackColor = SystemColors.ActiveCaption;
            buttonMessageBox.Location = new Point(295, 100);
            buttonMessageBox.Name = "buttonMessageBox";
            buttonMessageBox.Size = new Size(171, 95);
            buttonMessageBox.TabIndex = 0;
            buttonMessageBox.Text = "Ventana de Mensajes";
            buttonMessageBox.UseVisualStyleBackColor = false;
            buttonMessageBox.Click += buttonMessageBox_Click;
            // 
            // Form1
            // 
            AutoScaleDimensions = new SizeF(8F, 20F);
            AutoScaleMode = AutoScaleMode.Font;
            ClientSize = new Size(800, 450);
            Controls.Add(buttonMessageBox);
            Name = "Form1";
            Text = "Primer Proyecto";
            Load += Form1_Load;
            ResumeLayout(false);
        }

        private void Form1_Load(object sender, EventArgs e)
        {
            // Inicialización al cargar el formulario.
            // Se eliminó el "throw new NotImplementedException();" para evitar la excepción.
            // TODO: añadir aquí cualquier lógica de inicialización necesaria.
        }

        #endregion

        private Button buttonMessageBox;
    }
}
