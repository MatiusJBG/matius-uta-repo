package com.example.androidg06;

import android.os.Bundle;
import android.view.LayoutInflater;
import android.view.View;
import android.view.ViewGroup;
import android.widget.EditText;
import android.widget.TextView;
import android.widget.Toast;

import androidx.appcompat.app.AlertDialog;
import androidx.appcompat.app.AppCompatActivity;
import androidx.recyclerview.widget.LinearLayoutManager;
import androidx.recyclerview.widget.RecyclerView;

import java.util.List;

import retrofit2.Call;
import retrofit2.Callback;
import retrofit2.Response;
import retrofit2.Retrofit;
import retrofit2.converter.gson.GsonConverterFactory;

public class MainActivity extends AppCompatActivity {
    RecyclerView recyclerView;
    ApiService api;

    @Override
    protected void onCreate(Bundle savedInstanceState) {
        super.onCreate(savedInstanceState);
        setContentView(R.layout.activity_main);

        // Asegúrate de que esta IP sea la correcta de tu servidor actual
        api = new Retrofit.Builder().baseUrl("http://10.85.8.226/")
                .addConverterFactory(GsonConverterFactory.create())
                .build().create(ApiService.class);

        recyclerView = findViewById(R.id.recycleView);
        recyclerView.setLayoutManager(new LinearLayoutManager(this));
        findViewById(R.id.btnAgregar).setOnClickListener(v -> mostrarDialog(null));
        cargarEstudiantes();
    }

    void cargarEstudiantes() {
        api.getEstudiantes().enqueue(new Callback<List<Estudiante>>() {
            @Override
            public void onResponse(Call<List<Estudiante>> call, Response<List<Estudiante>> response) {
                if (response.isSuccessful() && response.body() != null) {
                    recyclerView.setAdapter(new EstudianteAdapter(response.body()));
                } else {
                    Toast.makeText(MainActivity.this, "Error en la respuesta del servidor", Toast.LENGTH_SHORT).show();
                }
            }

            @Override
            public void onFailure(Call<List<Estudiante>> call, Throwable t) {
                Toast.makeText(MainActivity.this, "Error de Conexión: " + t.getMessage(), Toast.LENGTH_LONG).show();
            }
        });
    }

    void mostrarDialog(Estudiante e) {
        View view = LayoutInflater.from(this).inflate(R.layout.dialog_estudiante, null);
        EditText etCedula = view.findViewById(R.id.etCedula);
        EditText etNombre = view.findViewById(R.id.etNombre);
        EditText etApellido = view.findViewById(R.id.etApellido);
        EditText etTelefono = view.findViewById(R.id.etTelefono);
        EditText etDireccion = view.findViewById(R.id.etDireccion);

        if (e != null) {
            etCedula.setText(e.getCedula());
            etCedula.setEnabled(false);
            etNombre.setText(e.getNombre());
            etApellido.setText(e.getApellido());
            etTelefono.setText(e.getTelefono());
            etDireccion.setText(e.getDireccion());
        }

        new AlertDialog.Builder(this)
                .setTitle(e == null ? "Nuevo Estudiante" : "Editar Estudiante")
                .setView(view)
                .setPositiveButton("Guardar", (dialog, which) -> {
                    String ced = etCedula.getText().toString();
                    String nom = etNombre.getText().toString();
                    String ape = etApellido.getText().toString();
                    String tel = etTelefono.getText().toString();
                    String dir = etDireccion.getText().toString();

                    Call<Void> call = (e == null) 
                        ? api.insertarEstudiantes(ced, nom, ape, tel, dir)
                        : api.actualizarEstudiante(ced, nom, ape, tel, dir);

                    call.enqueue(new Callback<Void>() {
                        @Override
                        public void onResponse(Call<Void> call, Response<Void> response) {
                            cargarEstudiantes();
                            Toast.makeText(MainActivity.this, "Guardado correctamente", Toast.LENGTH_SHORT).show();
                        }
                        @Override
                        public void onFailure(Call<Void> call, Throwable t) {
                            Toast.makeText(MainActivity.this, "Error al guardar", Toast.LENGTH_SHORT).show();
                        }
                    });
                })
                .setNegativeButton("Cancelar", null)
                .show();
    }

    void eliminar(String cedula) {
        new AlertDialog.Builder(this)
                .setTitle("Eliminar")
                .setMessage("¿Estás seguro de eliminar al estudiante con cédula " + cedula + "?")
                .setPositiveButton("Sí", (dialog, which) -> {
                    api.eliminarEstudiante(cedula).enqueue(new Callback<Void>() {
                        @Override
                        public void onResponse(Call<Void> call, Response<Void> response) {
                            cargarEstudiantes();
                            Toast.makeText(MainActivity.this, "Eliminado", Toast.LENGTH_SHORT).show();
                        }
                        @Override
                        public void onFailure(Call<Void> call, Throwable t) {
                            Toast.makeText(MainActivity.this, "Error al eliminar", Toast.LENGTH_SHORT).show();
                        }
                    });
                })
                .setNegativeButton("No", null)
                .show();
    }

    class EstudianteAdapter extends RecyclerView.Adapter<EstudianteAdapter.ViewHolder> {
        List<Estudiante> lista;
        EstudianteAdapter(List<Estudiante> lista) { this.lista = lista; }

        @Override
        public ViewHolder onCreateViewHolder(ViewGroup parent, int viewType) {
            return new ViewHolder(LayoutInflater.from(parent.getContext()).inflate(R.layout.item_estudiante, parent, false));
        }

        @Override
        public void onBindViewHolder(ViewHolder holder, int position) {
            Estudiante e = lista.get(position);
            holder.tvNombre.setText(e.getNombre() + " " + e.getApellido());
            holder.tvCedula.setText("Cédula: " + e.getCedula());
            holder.tvTelefono.setText("Teléfono: " + e.getTelefono());
            holder.tvDireccion.setText("Dirección: " + e.getDireccion());
            holder.btnEditar.setOnClickListener(v -> mostrarDialog(e));
            holder.btnEliminar.setOnClickListener(v -> eliminar(e.getCedula()));
        }

        @Override
        public int getItemCount() { return lista.size(); }

        class ViewHolder extends RecyclerView.ViewHolder {
            TextView tvNombre, tvCedula, tvTelefono, tvDireccion;
            View btnEditar, btnEliminar;
            ViewHolder(View v) {
                super(v);
                tvNombre = v.findViewById(R.id.tvNombre);
                tvCedula = v.findViewById(R.id.tvCedula);
                tvTelefono = v.findViewById(R.id.tvTelefono);
                tvDireccion = v.findViewById(R.id.tvDireccion);
                btnEditar = v.findViewById(R.id.btnEditar);
                btnEliminar = v.findViewById(R.id.btnEliminar);
            }
        }
    }
}
