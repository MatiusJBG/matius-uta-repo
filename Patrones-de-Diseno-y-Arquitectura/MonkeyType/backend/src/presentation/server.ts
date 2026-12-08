import express, { Router } from 'express';
import cors from 'cors';
import path from 'path';


interface ServerOptions {
    port?: number;
    routes: Router;
}

export class Server {

    public readonly app = express();
    private readonly port: number;
    private readonly routes: Router;

    constructor(options: ServerOptions) {
        const { port = 3100, routes } = options;
        this.port = port;
        this.routes = routes;
    }

    async start() {

        this.app.use(cors());

        this.app.use(express.json());
        this.app.use(express.urlencoded({ extended: true }));

        const frontendPath = path.join(__dirname, '../../../frontend');
        this.app.use(express.static(frontendPath));

        this.app.use(this.routes);

        this.app.get('/{*path}', (request, response) => {
            response.sendFile(path.join(frontendPath, 'index.html'));
        });

        this.app.listen(this.port, () => {
            console.log(`Server is running on port ${this.port}`);
            console.log(`Frontend available at: http://localhost:${this.port}`);
        });

    }
}


