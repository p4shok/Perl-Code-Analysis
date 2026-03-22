FROM perl:5.38

RUN apt-get update && apt-get install -y --no-install-recommends \
    apache2 \
    graphviz \
    libcgi-pm-perl \
    libarchive-zip-perl \
    && rm -rf /var/lib/apt/lists/*

RUN a2enmod cgid

WORKDIR /var/www

COPY cgi-bin/ /usr/lib/cgi-bin/
COPY public/ /var/www/html/
COPY lib/ /var/www/lib/
COPY project_metrics.pl /var/www/project_metrics.pl
COPY README.md /var/www/README.md

RUN chmod +x /usr/lib/cgi-bin/project_metrics.cgi /var/www/project_metrics.pl

EXPOSE 80

CMD ["apachectl", "-D", "FOREGROUND"]
