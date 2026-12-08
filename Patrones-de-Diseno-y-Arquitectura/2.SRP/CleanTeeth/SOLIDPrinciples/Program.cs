using CleanTeeth.Domain.Entities;
using CleanTeeth.Domain.Enums;
using CleanTeeth.Domain.Exceptions;
using CleanTeeth.Domain.ValueObjects;
using SOLIDPrinciples.Application.Interfaces;
using SOLIDPrinciples.Application.Services;
using SOLIDPrinciples.Infrastructure.Notifications.Emails;
using SOLIDPrinciples.Infrastructure.Notifications.SMS;
using SOLIDPrinciples.Infrastructure.Persistence;

namespace SOLIDPrinciples;

internal class Program
{
    static void Main(string[] args)
    {
        Console.WriteLine("╔════════════════════════════════════════════════════════════════════════════════════════╗");
        Console.WriteLine("║  PRINCIPIOS SOLID                                                                      ║");
        Console.WriteLine("║  PASO 2: INTERFACE SEGREGATION PRINCIPLE (ISP) - PRINCIPIO DESEGRECACION DE INTERFACES ║");
        Console.WriteLine("║  Sistema CleanTeeth - REFACTORIZADO                                                    ║");
        Console.WriteLine("╚════════════════════════════════════════════════════════════════════════════════════════╝\n");


        // CLINICA ABIERTA
        Console.WriteLine("╔══════════════════════════╗");
        Console.WriteLine("║ LA CLINICA ESTA ABIERTA  ║");
        Console.WriteLine("╚══════════════════════════╝\n");

        #region PRUEBAS
       // REGISTRO DE PACIENTES

       // PACIENTE1
       // Email patient1Email = new Email("juan@email.com");
       // Address patient1Address = new Address("Calle Falsa 123", "Ciudad", "15478");
       // PhoneNumber patient1Phone = new PhoneNumber("09993359388");
       // Patient patient1 = new Patient("Juan Perez", patient1Email, patient1Address, patient1Phone);

       // PACIENTE2
       // Email patient2Email = new Email("maria@email.com");
       // Address patient2Address = new Address("Avenida Siempre Viva 456", "Ciudad", "18034");
       // PhoneNumber patient2Phone = new PhoneNumber("09993359389");
       // Patient patient2 = new Patient("Maria Lopez", patient2Email, patient2Address, patient2Phone);

       // REGISTRO DE DENTISTAS

       // DENTISTA1
       // Email dentist1Email = new Email("smith@gmail.com");
       // Address dentist1Address = new Address("Calle Dentista 789", "Ciudad", "12345");
       // PhoneNumber dentist1Phone = new PhoneNumber("09993359390");
       // Dentist dentist1 = new Dentist("Dr. Smith", dentist1Email, dentist1Address, dentist1Phone);
       // dentist1.AddSpecialty(Specialty.Orthodontics);

       // DENTISTA2
       //Email dentist2Email = new Email("garcia@gmail.com");
       // Address dentist2Address = new Address("Avenida Dentista 321", "Ciudad", "15975");
       // PhoneNumber dentist2Phone = new PhoneNumber("09993359391");
       // Dentist dentist2 = new Dentist("Dra. Garcia", dentist2Email, dentist2Address, dentist2Phone);
       // dentist2.AddSpecialty(Specialty.GeneralDentistry);

       // DentalOffice dentalOffice = new DentalOffice("Clinica Principal");

       // DateTime baseDate = DateTime.UtcNow.Date.AddDays(1);

       // PROGRAMACION DE LA CITA

       //Console.WriteLine("\nCITA PROGRAMADA A LAS 14:00 CON UNA DURACION DE 1 HORA");

       // DateTime start1 = baseDate.AddHours(14); // 14:00 PM
       // TimeInterval timeInterval1 = new TimeInterval(start1, start1.AddHours(1));

       // Appointment appointment1 = new Appointment(
       //     patient1.Id,
       //     dentist1.Id,
       //     dentalOffice.Id,
       //     timeInterval1,
       //     AppointmentType.Cleaning
       // );

       // Crear servicios base para poder hacer Schedule
       // IAppointmentRespository repository = new DataBaseAppointmentRespository();
       // SendGridEmailNotificationService emailService = new SendGridEmailNotificationService();
       // TwilioSmService smsService = new TwilioSmService();
       // AppointmentService appointmentService = new AppointmentService(repository, emailService, smsService);

       // appointmentService.Schedule(appointment1, patient1Email, patient1);

       // PROGRAMACION DE LA CITA

       //Console.WriteLine("\nCITA PROGRAMADA A LAS 15:30 CON UNA DURACION DE 1 HORA");

       // DateTime start2 = baseDate.AddHours(15).AddMinutes(30); // 15:30 PM
       // TimeInterval timeInterval2 = new TimeInterval(start2, start2.AddHours(1));

       // Appointment appointment2 = new Appointment(
       //     patient2.Id,
       //     dentist2.Id,
       //     dentalOffice.Id,
       //     timeInterval2,
       //     AppointmentType.Treatment
       // );

       // appointmentService.Schedule(appointment2, patient2Email, patient2);

       // CITA DE LAS 14:00 SE MARCO COMO COMPLETADA
       // appointment1.Complete();
       // Console.WriteLine("\nPACIENTE 1 LLEGA AL CONSULTORIO");
       // Console.WriteLine("CITA DE LAS 14:00 SE MARCA COMO COMPLETADA");
       // Console.WriteLine($"ESTADO DE LA CITA DE LAS 14:00: {appointment1.Status}");


       // CITA DE LAS 15:30 SE MARCA COMO CANCELADA

       //appointment2.Cancel();
       // Console.WriteLine("\nPACIENTE 2 LLEGA AL CONSULTORIO");
       // Console.WriteLine("CITA DE LAS 15:30 SE MARCA COMO CANCELADA");
       // Console.WriteLine($"ESTADO DE LA CITA DE LAS 15:30 {appointment2.Status}");



       // Console.ReadLine();

        #endregion

        #region ESCENARIO 1 REGISTRAR AL PACIENTE 
        //POSIBLE ERROR DE VALIDACION DE EMAIL, SE INGRESA UN FORMATO INCORRECTO
        Console.WriteLine("ESCENARIO 1 - REGISTRAR AL PACIENTE - EMAIL NO VALIDO");
        try
        {
            Email patientInvalidEmail =new Email("maria.lopes.email.com");
            Address patientInvalidAddress = new Address("Garcia Moreno y laCuarta", "Ambato", "12345");
            PhoneNumber patientInvalidPhoneNumber = new PhoneNumber("0945789458");
            Patient patientInvalid = new Patient("Maria López", patientInvalidEmail, patientInvalidAddress, patientInvalidPhoneNumber);
        }
        catch(BusinessRuleException ex) 
        {
            Console.WriteLine($"Error : {ex.Message}");
        }



        #endregion

        #region ESCENARIO 2 PROGRAMAR LA CITA
        // ESCENARIO 1 FALLA POR EMAIL INVALIDO, SE INGRESA UN FORMATO INCORRECTO
        //RECREAR EL PACIENTE CON UN EMAIL VALIDO PARA PODER PROGRAMAR LA CITA
        Email patient5Email = new Email("marialopes@email.com");
        Address patient5Address = new Address("Garcia Moreno y la Cuarta", "Ambato", "12345");
        PhoneNumber patient5PhoneNumber = new PhoneNumber("0945789458");
        Patient patient5 = new Patient("Maria López", patient5Email, patient5Address, patient5PhoneNumber);

        //REGISTRAR AL DENTISTA
        DentalOffice dentalOffice5 = new DentalOffice("Clinica Principal");
        Email dentist5Email = new Email("ramirez@gmail.com"); 
        Address dentist5Address = new Address("Calle Dentista 789", "Riobamaba", "12345");
        PhoneNumber dentist5Phone = new PhoneNumber("09993359390");
        Dentist dentist5 = new Dentist("Dr. Ramirez", dentist5Email, dentist5Address, dentist5Phone);

        DateTime baseDate = DateTime.UtcNow.Date.AddDays(1);
        DateTime start5 = baseDate.AddHours(10); // 10:00 AM
        TimeInterval timeInterval5 = new TimeInterval(start5, start5.AddHours(1));

        Appointment cita5 = new Appointment(
            patient5.Id,
            dentist5.Id,
            dentalOffice5.Id,
            timeInterval5,
            AppointmentType.Cleaning
        );

        // Crear servicios base para poder hacer Schedule
        IAppointmentRespository repository = new DataBaseAppointmentRespository();
        //SendGridEmailNotificationService emailService = new SendGridEmailNotificationService();
        //TwilioSmService smsService = new TwilioSmService();
        //AppointmentService appointmentService = new AppointmentService(repository, emailService, smsService);
        Console.WriteLine("\nESCENARIO 2 - PROGRAMANDO LA CITA");

        Console.WriteLine("CITA PROGRAMADA A LAS 10:00 CON UNA DURACION DE 1 HORA");
        Console.WriteLine($"PACIENTE: {patient5.Name} DIRECCION: {patient5.Address} TELEFONO: {patient5.PhoneNumber}");
        Console.WriteLine($"DENTISTA: {dentist5.Name} DIRECCION: {dentist5.Address} TELEFONO: {dentist5.PhoneNumber}");
        Console.WriteLine($"CITA PROGRAMADA PARA EL DIA: {cita5.TimeInterval.Start} HASTA: {cita5.TimeInterval.End}");
        Console.WriteLine($"DURACION DE LA CITA EN MINUTOS: {cita5.TimeInterval.DurationInMinutes}");
        Console.WriteLine($"ESTADO DE LA CITA DE LAS 10:00: {cita5.Status}");

        #endregion

        #region ESCENARIO 3 CANCELAR LA CITA
        Console.WriteLine("\nESCENARIO 3 - CANCELANDO LA CITA");
        cita5.Cancel();
        Console.WriteLine($"CITA DE LAS 10:00 SE MARCA COMO CANCELADA ");
        #endregion

        #region ESCENARIO 4 CITAS EN EL PASADO
        Console.WriteLine("\nESCENARIO 4 CITAS EN EL PASADO");

        try
        {
            var ayer = DateTime.UtcNow.AddDays(-1);
            var intervalo = new TimeInterval(ayer, ayer.AddHours(1));
            Appointment citaInvalida = new Appointment(
                patient5.Id,
                dentist5.Id,
                dentalOffice5.Id,
                intervalo,
                AppointmentType.Cleaning
            );

        } catch (BusinessRuleException ex)
        {
            Console.WriteLine($"Error : {ex.Message}");
        }

        #endregion

        #region ESCENARIO 5 EMAIL INVALIDO
        Console.WriteLine("\nESCENARIO 5 - REGISTRAR AL PACIENTE - EMAIL NO VALIDO");
        try
        {
            Patient pacienteInvalido = new Patient(
            "Carlos Gomez",
            new Email("carlos.gomez.email.com"),
            new Address("Av. Siempre Viva 123", "Ciudad", "54321"),
            new PhoneNumber("0999123456"));

        }
        catch (Exception ex)
        {
            Console.WriteLine($"Error : {ex.Message}");

        }
        #endregion

        #region ESCENARIO 6 CITA DE TRATAMIENTO CORTA
        Console.WriteLine("\nESCENARIO 6 - CITA DE TRATAMIENTO CON DURACION MENOR A 30 MINUTOS");
        try
        {
            DateTime start6 = baseDate.AddHours(14); // 14:00 PM
            // Intervalo de solo 15 minutos (14:00 a 14:15)
            TimeInterval timeIntervalShort = new TimeInterval(start6, start6.AddMinutes(15));

            Appointment citaMalaDuracion = new Appointment(
                patient5.Id,
                dentist5.Id,
                dentalOffice5.Id,
                timeIntervalShort,
                AppointmentType.Treatment
            );
        }
        catch (BusinessRuleException ex)
        {
            Console.WriteLine($"Error controlado: {ex.Message}");
        }
        #endregion
    }
}