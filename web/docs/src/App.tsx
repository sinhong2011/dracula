import { createRouter, intentPreload } from "@solidjs/router"
import { fileRoutes } from "@solidjs/router/fs"
import { pageRoutes } from "virtual:file-routes"
import { AshlarRuntime, NavigationProgress } from "quartzdocs"
import { Loading } from "solid-js"
import "quartzdocs/styles.css"
import "./style.css"

const Router = createRouter({ routes: fileRoutes(pageRoutes), preloadLinks: intentPreload() })

export default function App() {
  return (
    <Router>
      {props => (
        <>
          <AshlarRuntime />
          <NavigationProgress />
          <Loading>{props.children}</Loading>
        </>
      )}
    </Router>
  )
}
