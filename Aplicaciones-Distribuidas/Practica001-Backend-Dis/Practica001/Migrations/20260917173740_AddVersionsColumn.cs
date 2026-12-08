using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace Practica001.Migrations
{
    /// <inheritdoc />
    public partial class AddVersionsColumn : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            // La columna Versions (rowversion) ya existe en la BD.
            // Esta migracion solo registra el estado actual del modelo.

            migrationBuilder.AlterColumn<string>(
                name: "IMAGEN_URL",
                table: "PRODUCTOS",
                type: "nvarchar(max)",
                nullable: true,
                oldClrType: typeof(string),
                oldType: "nvarchar(max)");

            migrationBuilder.AlterColumn<string>(
                name: "DESCRIPCION",
                table: "PRODUCTOS",
                type: "nvarchar(max)",
                nullable: true,
                oldClrType: typeof(string),
                oldType: "nvarchar(max)");

            // Versions ya existe como rowversion en la BD - no se agrega de nuevo
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropColumn(
                name: "Versions",
                table: "PRODUCTOS");

            migrationBuilder.AlterColumn<string>(
                name: "IMAGEN_URL",
                table: "PRODUCTOS",
                type: "nvarchar(max)",
                nullable: false,
                defaultValue: "",
                oldClrType: typeof(string),
                oldType: "nvarchar(max)",
                oldNullable: true);

            migrationBuilder.AlterColumn<string>(
                name: "DESCRIPCION",
                table: "PRODUCTOS",
                type: "nvarchar(max)",
                nullable: false,
                defaultValue: "",
                oldClrType: typeof(string),
                oldType: "nvarchar(max)",
                oldNullable: true);

            migrationBuilder.AddColumn<byte[]>(
                name: "ROW_VERSION",
                table: "PRODUCTOS",
                type: "rowversion",
                rowVersion: true,
                nullable: true);
        }
    }
}
