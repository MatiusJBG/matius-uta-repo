import { environmentVariables } from "./core/config";
import { MongoDatabase } from "./infrastructure/persistence/mongodb";
import { AppRoutes } from "./presentation/routes";
import { Server } from "./presentation/server";


(() => {
    startApplication();
})()

async function startApplication() {
    await MongoDatabase.connect({
        dbName: environmentVariables.MONGO_DB_NAME,
        mongoUrl: environmentVariables.MONGO_URL
    });

    new Server({
        port: environmentVariables.PORT,
        routes: AppRoutes.routes
    }).start();
}
