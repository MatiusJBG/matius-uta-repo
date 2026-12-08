namespace WinFormsAppTest

{
    public partial class Form1 : Form
    {
        public Form1()
        {
            InitializeComponent();
        }

        private void buttonMessageBox_Click(object sender, EventArgs e)
        {
            DialogResult result = MessageBox.Show("Mensaje de prueba mi tilin", "Titulo de la ventana", 
                MessageBoxButtons.YesNoCancel, MessageBoxIcon.Information);
            
            switch (result)
            {
                case DialogResult.Yes:
                    this.WindowState = FormWindowState.Maximized;
                    buttonMessageBox.BackColor = Color.Green;
                    break;
                case DialogResult.Cancel:
                    this.WindowState = FormWindowState.Normal;
                    break;                
                case DialogResult.No:
                    this.WindowState = FormWindowState.Minimized;
                    break;
            }
        }
    }
}
